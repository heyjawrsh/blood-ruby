# What the generator has to know about one class: receivers, argument kinds, signatures, hand-picked calls.
#
# A signature line is "names: alternative | alternative". Names start with "." for methods of the class
# itself. An alternative is a list of
#   kind     an argument from that pool          kind?    the same, given half the time
#   kind*    none to three of them               k:kind   a keyword, k:kind? half the time
#   &kind    a block, sometimes left out         &kind?   a block half the time
#   &kind!   a block, and without it the result is an enumerator that is looked into as well
#   =text    exactly this text                   >text    written behind the call
#   @3       this alternative is picked three times as often
class ClassSpec
  Sig = Struct.new(:tokens, :weight)
  Token = Struct.new(:type, :key, :kind, :mode)

  ALL = {}
  class << self
    def define(name, &blk) = ALL[name] = new(name).tap { it.instance_eval(&blk) }
    def names = ALL.keys.sort
    def find(name) = ALL[name] || ALL.values.find { it.nick == name }
  end

  attr_reader :name, :kinds, :sig, :by_hand, :shapes, :no_identity, :hand_only, :kernel_names, :sources

  def initialize(name)
    @name = name
    @owners = [name]
    @kinds, @sig, @by_hand, @sources = {}, {}, Hash.new { |h, k| h[k] = [] }, {}
    @shapes, @no_identity, @hand_only, @few = [], [], [], []
    @constants = true
  end

  def nick(name = nil) = name ? @nick = name : @nick
  def owners(*names) = names.empty? ? @owners : @owners = names
  # only these methods of the owners belong to the group
  def names(*names) = @kernel_names = names
  # expressions, or a block that is run in the generator
  def recv(*texts, &blk) = texts.empty? && !blk ? @recv : @recv = blk || texts
  def owner_recv = @owner_recv ||= {}
  # receiver for private methods of a module
  def host(text = nil) = text ? @host = text : @host
  def kind(name, *texts, &blk) = @kinds[name.to_s] = blk || texts
  # classes and constants the calls need, by name. Only the ones a call mentions go into its program.
  def helper(name, source) = @sources[name] = source
  def shape(*names) = @shapes.concat(names)
  def few(*names) = names.empty? ? @few : @few.concat(names)
  def no_identity!(*names) = @no_identity.concat(names)
  def only_by_hand(*names) = @hand_only.concat(names)

  # Calls that random generation would not reach. One call per line. "r = ...; " in front gives a receiver.
  def hand(name, text) = @by_hand[name].concat(text.lines(chomp: true).map(&:strip).reject(&:empty?))

  def sigs(text)
    text.each_line(chomp: true) do |line|
      next if line.strip.empty?
      names, alts = line.split(/:(?=\s|\z)/, 2)
      parsed = " #{alts} ".split(/\s\|(?=\s)/, -1).map { parse(it) }
      names.split.each { @sig[it] = parsed }
    end
  end

  private

  def parse(alt)
    weight = 1
    tokens = alt.split.filter_map do |t|
      case t
      when /\A@(\d+)\z/ then weight = $1.to_i; nil
      when /\A=(.+)\z/ then Token.new(:text, nil, $1)
      when /\A>(.+)\z/ then Token.new(:after, nil, $1)
      when /\A&(\w+)([?!]?)\z/ then Token.new(:block, nil, $1, $2)
      when /\A(\w+):(\w+)(\??)\z/ then Token.new(:key, $1, $2, $3)
      when /\A(\w+)([?*]?)\z/ then Token.new(:arg, nil, $1, $2)
      else raise "bad signature token #{t}" end
    end
    Sig.new(tokens, weight)
  end
end
