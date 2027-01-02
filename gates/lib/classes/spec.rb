# What the generator has to know about one class: receivers, argument kinds, signatures, hand-picked calls.
#
# A signature line is "names: alternative | alternative". Names start with "." for methods of the class
# itself. An alternative is a list of
#   kind     an argument from that pool          kind?    the same, given half the time
#   kind*    none to three of them               k:kind   a keyword, k:kind? half the time
#   &kind    a block, sometimes left out         &kind?   a block half the time
#   &kind!   a block, and without it the result is an enumerator that is looked into as well
#   =text    exactly this text                   >text    written behind the call
#   !kind    the whole call, from that pool. NAME in it stands for the method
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

  attr_reader :name, :kinds, :sig, :by_hand, :shapes, :no_identity, :hand_only, :kernel_names, :sources, :kept, :ordinary, :loose

  def initialize(name)
    @name = name
    @owners = [name]
    @kinds, @sig, @by_hand, @sources = {}, {}, Hash.new { |h, k| h[k] = [] }, {}
    @ordinary, @loose = Hash.new { |h, k| h[k] = [] }, Hash.new { |h, k| h[k] = [] }
    @shapes, @no_identity, @hand_only, @few, @kept = [], [], [], [], []
  end

  # a line run first in every program on both sides, for a class that has to be required
  def preamble(text = nil) = text ? @preamble = text : @preamble
  # how an object `r` of this class is shown, as a receiver and as a result, where inspect says too little
  def look(text = nil) = text ? @look = text : @look
  # public methods inherited from anywhere but these modules are asked for as well
  def inherited_beyond(*names) = names.empty? ? @inherited_beyond : @inherited_beyond = names
  def nick(name = nil) = name ? @nick = name : @nick
  def owners(*names) = names.empty? ? @owners : @owners = names
  # only these methods of the owners belong to the group
  def names(*names) = @kernel_names = names
  # expressions, or a block that is run in the generator
  def recv(*texts, &blk) = texts.empty? && !blk ? @recv : @recv = blk || texts
  # receivers for one owner of a group, or for single methods
  def recv_of(owner, *texts) = (@owner_recv ||= {})[owner] = texts
  def recv_for(names, *texts, &blk) = names.split.each { (@method_recv ||= {})[it] = blk || texts }
  def receivers(m) = @method_recv&.[](m.key) || @owner_recv&.[](m.owner) || @recv
  # what `new` is called on when the owner of `initialize` is not it
  def makes(name = nil) = name ? @makes = name : @makes
  # private methods are called as functions, as `Integer()` is
  def functions(yes = nil) = yes ? @functions = yes : @functions
  # receiver for private methods of a module
  def host(text = nil) = text ? @host = text : @host
  def kind(name, *texts, &blk) = @kinds[name.to_s] = blk || texts
  # classes and constants the calls need, by name. Only the ones a call mentions go into its program.
  def helper(name, source) = @sources[name] = source
  def shape(*names) = @shapes.concat(names)
  # for groups with few methods, and for methods with a language of their own, such as format
  def calls(n = nil) = n ? @calls = n : @calls
  def many(*names) = names.empty? ? (@many ||= []) : many.concat(names)
  def few(*names) = names.empty? ? @few : @few.concat(names)
  # methods that never return when an argument is left out
  def keep_count(*names) = @kept.concat(names)
  def no_identity!(*names) = @no_identity.concat(names)
  def only_by_hand(*names) = @hand_only.concat(names)

  # The most ordinary uses of each method: "names;; call;; call". NAME in a call stands for the method.
  # Every one of these has to be right. A module function that exists twice gets them in both forms.
  def usual(text)
    text.each_line(chomp: true) do |line|
      next if line.strip.empty?
      names, *calls = line.split(/\s*;;\s*/)
      names.split.each { @ordinary[it].concat(calls) }
    end
  end

  # Hand-picked calls that need another class of the fan-out, or where another right answer is possible.
  # They count like generated ones.
  def across(name, text) = @loose[name].concat(text.lines(chomp: true).map(&:strip).reject(&:empty?))

  # What counts as an ordinary generated call: see Plain.
  def plain_allows(re = nil) = re ? @plain_allows = re : @plain_allows
  def plain_refuses(re = nil) = re ? @plain_refuses = re : @plain_refuses

  # Calls that random generation would not reach, and every one has to be right. One call per line. "r = ...; " in front gives a receiver.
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
      when /\A!(\w+)\z/ then Token.new(:whole, nil, $1)
      when /\A&(\w+)([?!]?)\z/ then Token.new(:block, nil, $1, $2)
      when /\A(\w+):(\w+)(\??)\z/ then Token.new(:key, $1, $2, $3)
      when /\A(\w+)([?*]?)\z/ then Token.new(:arg, nil, $1, $2)
      else raise "bad signature token #{t}" end
    end
    Sig.new(tokens, weight)
  end
end
