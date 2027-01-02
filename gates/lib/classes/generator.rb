# Makes the calls of one method from its signatures, seeded per method, so that a run with --method
# makes the same calls as a full run.
# kind is hand0, hand1, ... for hand-picked calls, plain for ordinary generated ones, edge for all others,
# across0, ... for hand-picked ones that count like edge calls, and constant.
Call = Struct.new(:id, :method, :recv, :expr, :shape, :kind, :no_identity) do
  def tier = kind.sub(/\d+\z/, '')
  # these have to be right without exception
  def strict? = %w[hand plain constant].include?(tier)


  # the call as a program of its own
  def snippet(sources, preamble = nil)
    [*preamble, *Generator.needs(self, sources).map { sources[it] }, 'y = []; k = 0', *(recv && "r = #{recv}"), expr].join("\n")
  end
end

Method_ = Struct.new(:owner, :type, :name) do # type is :public, :private or :singleton
  def key = type == :singleton ? ".#{name}" : name.to_s # as signatures name it
  def id = "#{owner}#{type == :singleton ? '.' : '#'}#{name}"
end

class Generator
  include Pools

  INFIX = %w[+ - * / % ** == != === =~ < <= > >= <=> << >> & | ^].freeze
  ENUM_TAILS = ['', '', '.size', '.first(3)', '.to_a', '.with_index(1).to_a', '.with_index { |x, i| y << [x, i]; x }', '.each { |*x| y << x; x }'].freeze
  ODD_ARGUMENT = 0.12 # share of calls where one argument is replaced by something of another kind
  ODD_COUNT = 0.05    # share of calls with an argument too many or too few
  ODD_BLOCK = 0.22
  FROZEN = 0.07

  PLAIN = 12          # ordinary calls per method, as far as there are that many

  attr_reader :rng, :spec, :plain

  def initialize(spec, seed, count)
    @spec, @seed, @count = spec, seed, count
    @sources = Pools::HELPERS.merge(spec.sources).transform_values { Pools.named(it) }
  end
  attr_reader :sources

  # helper classes a call mentions, and the ones those mention, in the order they have to be defined
  def self.needs(call, sources)
    want = [call.recv, call.expr].compact
    found = []
    until want.empty?
      names = want.join(' ').scan(/\b[A-Z]\w*/).uniq.select { sources.key?(it) } - found
      found.concat(names)
      want = names.map { sources[it] }
    end
    sources.keys & found
  end

  # hand-picked calls first, then generated ones. No call appears twice.
  def calls(m)
    @plain = false
    @rng = Variant.rng(@seed, m.id)
    out = by_hand(m)
    return out if spec.hand_only.include?(m.key)
    seen = out.to_h { [[it.recv, it.expr], true] }
    out.concat(ordinary(m, seen))
    want = spec.few.include?(m.key) || twin?(m) ? (@count / 4r).ceil : spec.many.include?(m.key) ? @count * 3 : @count
    made = 0
    (want * 5).times do
      break if made >= want
      c = one(m)
      next if seen[[c.recv, c.expr]]
      next unless Ruby::Prism.parse(c.expr).errors.all? { it.type == :invalid_yield }
      seen[[c.recv, c.expr]] = true
      out << c
      made += 1
    end
    out
  end

  # Ordinary calls: the same generator without its odd turns, and only what passes Plain.
  def ordinary(m, seen)
    @plain = true
    @rng = Variant.rng(@seed, "plain #{m.id}")
    out = []
    want = spec.few.include?(m.key) || twin?(m) ? PLAIN / 3 : PLAIN
    (want * 30).times do
      break if out.size >= want
      c = one(m)
      next if seen[[c.recv, c.expr]] || c.shape || !Plain.ok?(c, spec)
      next unless Ruby::Prism.parse(c.expr).success?
      seen[[c.recv, c.expr]] = true
      c.kind = 'plain'
      out << c
    end
    out
  ensure
    @plain = false
    @rng = Variant.rng(@seed, m.id)
  end

  # where the calls of a method come from, for --list
  def source(m)
    return 'hand' if spec.hand_only.include?(m.key)
    sigs_of(m) ? 'signature' : 'generic'
  end

  private

  # A module function exists twice, as `Math.sqrt` and as `sqrt` where Math is included. One of them has
  # the signature, the other one gets fewer calls.
  def other_key(m) = m.type == :singleton ? m.name.to_s : ".#{m.name}"
  def twin?(m) = m.type != :public && !spec.sig.key?(m.key) && spec.sig.key?(other_key(m))
  def sigs_of(m) = spec.sig[m.key] || (spec.sig[other_key(m)] if twin?(m))

  def by_hand(m)
    text = usual(m).map { ['hand', it] } + spec.by_hand[m.key].map { ['hand', it] } + spec.loose[m.key].map { ['across', it] }
    text.uniq(&:last).each_with_index.map do |(kind, line), i|
      recv = line[/\Ar = (.*?); (?=\S)/, 1]
      call(m, recv, recv ? line.sub(/\Ar = .*?; (?=\S)/, '') : line, "#{kind}#{i}")
    end
  end

  def usual(m)
    return spec.ordinary[m.key].map { it.gsub('NAME', m.name.to_s) } if spec.ordinary.key?(m.key)
    return [] unless twin?(m)
    spec.ordinary.fetch(other_key(m), []).filter_map do |text|
      if m.type == :singleton then text.gsub(/(?<!\.)NAME(?=\()/, "#{m.owner}.#{m.name}")
      else "r = #{spec.host}; #{text.gsub(/\b#{m.owner}\.NAME\(/, "r.send(:#{m.name}, ").gsub('NAME', m.name.to_s)}" end
    end
  end

  def call(m, recv, expr, kind)
    shape = spec.shapes.include?(m.key) && !expr.include?('Random.new(')
    Call.new(m.id, m, recv, expr, shape, kind, spec.no_identity.include?(m.key))
  end

  def one(m)
    sigs = sigs_of(m) || generic(m)
    sig = sigs.flat_map { [it] * it.weight }.then { pick(it) }
    return call(m, nil, value(sig.tokens[0].kind).sub('NAME', head(m)), 'edge') if sig.tokens[0]&.type == :whole
    recv = receiver(m)
    args, keys, block, after = arguments(m, sig)
    text = write(m, args, keys, block)
    call(m, recv, text + after, 'edge')
  end

  # how a whole call in a pool names the method it is for
  def head(m) = spec.functions && m.type == :private ? m.name.to_s : "#{m.owner}.#{m.name}"

  def receiver(m)
    return if m.type == :singleton || spec.functions
    return spec.host if spec.host && m.type == :private
    from = spec.receivers(m)
    text = from.is_a?(Proc) ? instance_exec(&from) : pick(from)
    !plain && chance(FROZEN) && spec.kinds['mutation'] ? "#{text}.freeze" : text
  end

  # what C methods do not tell: the arity is all there is, so any kind of argument
  def generic(m)
    eval(spec.preamble, TOPLEVEL_BINDING) if spec.preamble
    mod = Object.const_get(m.owner)
    meth = m.type == :singleton ? mod.method(m.name) : mod.instance_method(m.name)
    n = meth.arity
    tokens = Array.new(n.negative? ? -n - 1 : n) { ClassSpec::Token.new(:arg, nil, 'any', '') }
    tokens += [ClassSpec::Token.new(:arg, nil, 'any', '*')] if n.negative?
    meth.parameters.each { |type, name| tokens << ClassSpec::Token.new(:key, name, 'any', '?') if %i[key keyreq].include?(type) }
    [ClassSpec::Sig.new(tokens, 1)]
  end

  def value(kind)
    own = spec.kinds[kind] or return send("k_#{kind}").to_s
    (own.is_a?(Proc) ? instance_exec(&own) : pick(own)).to_s
  end

  def arguments(m, sig)
    args, keys, block, after = [], [], nil, +''
    sig.tokens.each do |t|
      case t.type
      when :text then args << t.kind
      when :after then after << t.kind
      when :arg
        times = { '' => 1, '?' => rng.rand(2), '*' => pick([0, 1, 1, 1, 2, 2, 3]) }[t.mode]
        # an optional argument may only be left out when nothing follows
        times.times { args << value(t.kind) }
        break if t.mode == '?' && times.zero? && sig.tokens.none? { %i[block key].include?(it.type) }
      when :key then keys << "#{t.key}: #{value(t.kind)}" if t.mode == '' || chance(0.5)
      when :block
        given = t.mode == '?' ? chance(0.6) : chance(0.85)
        if given
          mutation = spec.kinds['mutation'] && value('mutation')
          block = !%w[until cmp].include?(t.kind) && rng.rand < ODD_BLOCK && !plain ? odd_block(mutation) : send("b_#{t.kind}")
        elsif t.mode == '!'
          after << pick(ENUM_TAILS)
        end
      end
    end
    return [args, keys, block, after] if plain
    args[rng.rand(args.size)] = k_any if !args.empty? && chance(ODD_ARGUMENT)
    if chance(ODD_COUNT) && !spec.kept.include?(m.key)
      args.empty? || chance(0.5) ? args << k_any : args.pop
    elsif chance(0.012)
      keys << 'zork: 1'
    end
    [args, keys, block, after]
  end

  def write(m, args, keys, block)
    name = m.name.to_s
    list = (args + keys).join(', ')
    return "#{name}(#{[*args, *keys].join(', ')})" if spec.functions && m.type == :private
    if m.type == :private
      return "#{spec.makes || m.owner}.new(#{list})#{" #{block}" if block && !block.start_with?('&')}" if name == 'initialize' && chance(0.7) && !block&.start_with?('&')
      return "r.send(#{[":#{name}", *args, *keys, *(block if block&.start_with?('&'))].join(', ')})#{" #{block}" if block && !block.start_with?('&')}"
    end
    on = m.type == :singleton ? m.owner : 'r'
    if block.nil? && keys.empty?
      return "#{on}[#{list}]" if name == '[]'
      return "#{on}[#{args[0..-2].join(', ')}] = #{args[-1]}" if name == '[]=' && args.size > 1 && chance(0.6)
      return "#{on} #{name} #{args[0]}" if INFIX.include?(name) && args.size == 1 && chance(0.6)
      return "#{on}.#{name} #{args[0]}" if name.match?(/\A\w+=\z/) && args.size == 1
      return "#{name[0]}#{on}" if %w[-@ +@ ~].include?(name) && args.empty?
    end
    return "#{on}.send(:#{name}#{", #{list}" unless list.empty?})" if name.match?(/\A\w+=\z/)
    passed = [*args, *keys, *(block if block&.start_with?('&'))].join(', ')
    "#{on}.#{name}#{"(#{passed})" unless passed.empty? && chance(0.8) && name.match?(/\A[a-z]\w*[?!]?\z/)}#{" #{block}" if block && !block.start_with?('&')}"
  end
end

# Decides whether a generated call is one that ordinary programs make: small integers, short decimals,
# short ASCII strings, simple arrays and hashes, no conversion objects and no edge values. A call that
# raises in CRuby is not ordinary either, which the gate only knows after running it.
module Plain
  ODD = /(?<![\w])(?:#{(Pools::HELPERS.keys - %w[Each Cmp]).join('|')})\b|Object\.new|BasicObject|Float::|\*\*|[^\x20-\x7e]|
         \\(?!n)|\.b\b|encod|Encoding|freeze|\.dup\b|compare_by_identity|zork|nope|lambda|proc|->|allocate|-0\.0|\d\.?\d*e[-+]?\d|\d{5}|\.\d{5}|
         \d[ri]\b|Rational|Complex|\(q = |&nil|&3|\.hash\b|"[^"]{25,}"|\.inspect\z/x

  def self.ok?(call, spec)
    # the method may well be called encode or **, so its own name does not count
    text = "#{call.recv}; #{call.expr.sub(/(?:\.|\br |\A)#{Regexp.escape(call.method.name.to_s)}(?!\w)/, '.it')}"
    allowed = spec.plain_allows and text = text.gsub(allowed, '')
    !ODD.match?(text) && !spec.plain_refuses&.match?(text)
  end
end
