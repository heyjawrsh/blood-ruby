# Argument pools shared by all classes. Everything is Ruby source text, so a failing call can be pasted.
module Pools
  # Objects that take part in implicit conversions. Plain Ruby on purpose: BIN has to run them.
  HELPERS = {
    'ToInt' => 'class ToInt; def initialize(v); @v = v; end; def to_int; @v; end; def inspect; "ToInt(#{@v.inspect})"; end; end',
    'ToStr' => 'class ToStr; def initialize(v); @v = v; end; def to_str; @v; end; def inspect; "ToStr(#{@v.inspect})"; end; end',
    'ToS' => 'class ToS; def initialize(v); @v = v; end; def to_s; @v; end; def inspect; "ToS(#{@v.inspect})"; end; end',
    'ToAry' => 'class ToAry; def initialize(v); @v = v; end; def to_ary; @v; end; def inspect; "ToAry(#{@v.inspect})"; end; end',
    'ToHash' => 'class ToHash; def initialize(v); @v = v; end; def to_hash; @v; end; def inspect; "ToHash(#{@v.inspect})"; end; end',
    'ToProc' => 'class ToProc; def initialize(v); @v = v; end; def to_proc; w = @v; proc { |x| [w, x] }; end; def inspect; "ToProc(#{@v.inspect})"; end; end',
    'ToF' => 'class ToF < Numeric; def initialize(v); @v = v; end; def to_f; @v; end; def inspect; "ToF(#{@v.inspect})"; end; end',
    'ToR' => 'class ToR; def initialize(v); @v = v; end; def to_r; @v; end; def inspect; "ToR(#{@v.inspect})"; end; end',
    'Coerce' => 'class Coerce; def initialize(v); @v = v; end; def coerce(other); [other, @v]; end; def inspect; "Coerce(#{@v.inspect})"; end; end',
    'BadCoerce' => 'class BadCoerce; def coerce(other); :no; end; def inspect; "BadCoerce"; end; end',
    'Cmp' => 'class Cmp; include Comparable; attr_reader :v; def initialize(v); @v = v; end; def <=>(other); other = other.v if Cmp === other; @v <=> other; end; ' \
             'def succ; Cmp.new(@v.succ); end; def hash; @v.hash; end; def eql?(other); Cmp === other && @v.eql?(other.v); end; def inspect; "Cmp(#{@v.inspect})"; end; end',
    'NoCmp' => 'class NoCmp; include Comparable; def <=>(other); nil; end; def inspect; "NoCmp"; end; end',
    'Each' => 'class Each; include Enumerable; def initialize(*v); @v = v; end; def each; i = 0; while i < @v.size; yield @v[i]; i += 1; end; self; end; ' \
              'def inspect; "Each(#{@v.inspect})"; end; end',
    'Each2' => 'class Each2; include Enumerable; def initialize(*v); @v = v; end; def each; i = 0; while i < @v.size; yield @v[i], i; i += 1; end; :done; end; ' \
               'def inspect; "Each2(#{@v.inspect})"; end; end',
    'OnlyEach' => 'class OnlyEach; def each; yield 1; yield 2; end; def inspect; "OnlyEach"; end; end',
    'Plain' => 'class Plain; def inspect; "Plain"; end; end',
    'Same' => 'class Same; def initialize(v); @v = v; end; def ==(other); other == @v; end; def ===(other); other == @v; end; def inspect; "Same(#{@v.inspect})"; end; end',
    'Str' => 'class Str < String; end',
    'Ary' => 'class Ary < Array; end',
    'Hsh' => 'class Hsh < Hash; end',
    'Boom' => 'class Boom < StandardError; end'
  }.freeze

  # The default to_s holds an address, and blocks that sort by to_s would sort by that.
  def self.named(source)
    return source if source.match?(/def to_s\b/) || !source.match?(/def inspect\b.*end\z/m)
    source.sub(/end\z/, 'def to_s; inspect; end; end')
  end

  SMALL = %w[0 1 2 3 4 5 -1 -2 -3 7].freeze
  INTS = %w[0 1 -1 2 3 -3 7 -7 10 12 64 100 255 -256 1000003 2**31 (2**31-1) -2**31 2**32 2**53 (2**53+1) 2**62 (2**62-1) -2**62 (-2**62-1)
            2**63 (2**63-1) -2**63 (-2**63-1) 2**64 -2**64 (2**64+1) 3**50 -3**50 10**30 2**128].freeze
  FLOATS = %w[0.0 -0.0 1.0 -1.0 0.5 -0.5 1.5 2.5 -2.5 0.1 3.14159 -7.25 100.0 1e-5 0.0001 1e15 1e16 1e20 123456789.123456789 1e22 1.0e100 1e300 -1e300 5e-324
              2.2250738585072014e-308 1e-310 Float::MAX Float::MIN Float::EPSILON Float::INFINITY -Float::INFINITY Float::NAN].freeze
  RATIONALS = %w[0r 1r 3r -2r 1/2r (1/3r) (-7/2r) 5/2r 1.25r (22/7r) (10**20/3r)].freeze
  COMPLEXES = %w[0i 1i 2i (1+2i) (3-4i) (1.5+0.5i) Complex(3,0) Complex(3,0.0) (1/2r+3i)].freeze
  WORDS = %w[a b c z ab abc hello Hello WORLD foo bar az zz a9 Zz].freeze
  SYMBOLS = %w[:a :b :c :abc :foo :to_s :size :upcase :nope :"a\ b" :"" :[] :+ :foo= :foo? :@iv :A].map { it.tr('\\', '') }.freeze
  ODD = ['nil', 'true', 'false', '0', '3', '-1', '1.5', '"a"', '""', '"7"', ':a', '[]', '[1, 2]', '{}', '{a: 1}', '(1..3)', 'Object.new', 'Plain.new', 'String', 'Comparable',
         '2**64', '3r', '2i', '/a/', 'ToInt.new(2)', 'ToInt.new("x")', 'ToStr.new("b")', 'ToStr.new(4)', 'ToAry.new([1, 2])', 'ToAry.new(3)', 'ToHash.new({a: 1})', 'ToHash.new(5)',
         'Cmp.new(1)', 'NoCmp.new', 'Coerce.new(2)', 'BadCoerce.new', 'Each.new(1, 2)', 'Float::NAN', 'ToS.new("s")'].freeze

  # the generator mixes these in; `rng` is its Random
  def pick(list) = list[rng.rand(list.size)]
  # for ordinary calls the likely branch is always taken, because the other one holds the edge cases
  def chance(share) = plain && share >= 0.75 ? true : plain && share <= 0.25 ? false : rng.rand < share

  def k_small = pick(SMALL)
  # a count or position: small, at times converted, at times beyond what fits
  def k_n = chance(0.86) ? pick(SMALL) : pick(%w[ToInt.new(2) ToInt.new(-1) 2.9 -0.5 1.0 2**62 2**64 -2**64 nil 3r])
  def k_nat = chance(0.9) ? pick(%w[0 1 2 3 4 5 6]) : pick(%w[-1 ToInt.new(2) 2.9 2**64])
  def k_int = chance(0.55) ? pick(INTS) : (chance(0.7) ? rng.rand(-1000..1000) : rng.rand(-(1 << 70)..(1 << 70))).then { it.negative? ? "(#{it})" : it.to_s }
  def k_float = chance(0.6) ? pick(FLOATS) : ((rng.rand - 0.5) * 10.0**rng.rand(-6..18)).then { it.negative? ? "(#{it})" : it.to_s }
  def k_rat = chance(0.6) ? pick(RATIONALS) : "Rational(#{rng.rand(-50..50)}, #{rng.rand(1..30)})"
  def k_cpx = chance(0.6) ? pick(COMPLEXES) : "Complex(#{rng.rand(-9..9)}, #{rng.rand(-9..9)})"
  def k_real = send(pick(%i[k_int k_int k_float k_float k_rat]))
  def k_num = chance(0.86) ? k_real : k_cpx
  # the other side of an arithmetic operator
  def k_operand = chance(0.82) ? k_num : pick(%w[Coerce.new(2) Coerce.new(1.5) BadCoerce.new nil "1" :a Cmp.new(1) ToInt.new(2) [] ToF.new(2.0) Plain.new])
  def k_digits = chance(0.88) ? rng.rand(-22..22).to_s : pick(%w[ToInt.new(1) 1.9 400 -400 2**64 nil "1"])
  def k_half = chance(0.85) ? pick(%w[:up :down :even nil "up" "even"]) : pick(%w[:odd "x" 1 ToStr.new("down")])
  def k_bool = pick(%w[true false true false nil])
  def k_any = pick(ODD)
  def k_sym = pick(SYMBOLS)
  def k_name = chance(0.6) ? pick(SYMBOLS) : k_word
  def k_class = pick(%w[Integer String Symbol Object Comparable Numeric NilClass Array])

  def quote(s) = '"' + s.gsub(/["\\]|#(?=[{$@])/) { "\\#{it}" }.gsub("\n", '\n').gsub("\t", '\t').gsub("\0", '\0') + '"'
  def k_word = quote(chance(0.7) ? pick(WORDS) : Array.new(rng.rand(1..4)) { pick(%w[a b c x y z]) }.join)

  TEXTS = ['""', '" "', '"a"', '"abc"', '"hello world"', '"Hello World"', '"  pad  "', '"\t x\n"', '"a,b,,c,"', '"aabbcc"', '"line one\nline two\n"', '"one\r\ntwo\r\n\n"', '"12abc"', '"-3.5e2x"',
           '"0x1F"', '"zz"', '"az9"', '"Zz"', '"a-9"', '"\u00e9t\u00e9"', '"\u00c9COLE stra\u00dfe"', '"\u65e5\u672c\u8a9e"', '"a\u{1F600}b"', '"e\u0301x"', '"\0nul\0"', '"\e[0m"', '"#{1}x"',
           '"\xff"', '"ab\xE3\x81"', '"\xE3\x81\x82\xFFz"', '"\xff\x00a".b', '"abc".b', '"\u00e9".b', '"abc".dup.force_encoding("US-ASCII")', '"ab\xff".dup.force_encoding("US-ASCII")', 'Str.new("sub")'].freeze
  PIECES = ['a', 'b', 'ab', 'A', 'Z', '1', '9', ' ', ' ', ',', '-', "\n", 'l', 'lo', 'x', 'é', 'ß', '日', '本', '😀', '.', '_'].freeze
  def k_text
    return pick(TEXTS) if chance(0.6)
    quote(Array.new(rng.rand(1..8)) { pick(PIECES) }.join)
  end
  # an argument where a string belongs
  def k_str = chance(0.55) ? k_word : chance(0.8) ? k_text : pick(['ToStr.new("b")', 'ToStr.new("")', 'nil', ':a', '1', 'ToStr.new(1)', 'Str.new("a")'])

  def k_elem = pick(['1', '2', '3', '0', '-1', '4', 'nil', '"a"', '"b"', ':a', '1.0', '2.5', '[1, 2]', 'true', '5', '1', '2', '3'])
  def items(kind, max = 5) = Array.new(rng.rand(0..max)) { send("k_#{kind}") }.join(', ')
  def k_ints = "[#{Array.new(rng.rand(0..6)) { rng.rand(-4..9) }.join(', ')}]"
  def k_words = "[#{Array.new(rng.rand(0..5)) { k_word }.join(', ')}]"
  def k_mixed = "[#{items(:elem)}]"
  def k_array = send(pick(%i[k_ints k_ints k_words k_mixed]))
  def k_ary = chance(0.88) ? k_array : pick(['ToAry.new([1, 2])', 'ToAry.new([])', 'nil', '3', '"a"', '(1..3)', '{a: 1}', 'ToAry.new(1)', 'Ary[1, 2]'])
  def k_hash = "{#{Array.new(rng.rand(0..4)) { "#{pick(%w[a b c d])}: #{k_elem}" }.uniq { it[0] }.join(', ')}}"
  # anything with each, and a few that have none
  def k_enum = chance(0.85) ? pick([k_array, k_array, '(1..3)', '{a: 1, b: 2}', 'Set[1, 2]', 'Each.new(3, 1)', '[2, 3].each']) : pick(['nil', '5', '"a"', 'OnlyEach.new', 'ToAry.new([1, 2])', 'Plain.new'])
  def k_pair = pick(["[#{k_sym}, #{k_elem}]", "[#{k_elem}, #{k_elem}]"])
  def k_range
    a, b = rng.rand(-4..5), rng.rand(-4..8)
    pick(["(#{a}..#{b})", "(#{a}..#{b})", "(#{a}...#{b})", "(#{a}..)", "(..#{b})", "(...#{b})", '("a".."c")', '(nil..nil)', '(1.5..4)', '(0..2**64)', '((0..6) % 2)', '(1..5).step(2)'])
  end
  def k_method_name = pick(%w[:to_s :size :class :itself :succ :nope])

  # --- blocks. `y` collects what was yielded, `k` counts, `r` is the receiver.
  MAPS = ['x', '[x]', 'x.to_s', 'x.class', 'nil', 'x.inspect.size', 'x == 2 ? nil : x', '[x, k]', 'x.hash == 0'].freeze
  TESTS = ['x', 'nil', 'true', 'x == 2', 'x.to_s.size > 1', 'x.nil?', '(k += 1).even?', '(k += 1) < 3', '!x', 'x != 1'].freeze
  ORDERS = ['a <=> b', 'b <=> a', 'a.to_s <=> b.to_s', 'b.to_s <=> a.to_s', 'a.to_s.size <=> b.to_s.size', '(a <=> b).to_f', '(a <=> b).to_i * 2**64', 'nil', '0', '"x"'].freeze
  KEYS = ['x.to_s', 'x.class.to_s', 'x.inspect', '-x', 'x', 'x.to_s.size', '[x.to_s, 1]', 'x.hash == 0', 'nil', '1'].freeze
  FOLDS = ['a', 'b', '[a, b]', 'a.to_s + b.to_s', 'a + b', 'nil'].freeze

  def log(params, seen, body) = "{ |#{params}| y << #{seen}; #{body} }"

  # what every kind of block has in common: leaving early, raising, and objects in place of a block
  def odd_block(mutation)
    list = ['{ |x| y << x; break 7 }', '{ |x| y << x; break }', '{ |x| next 3 if y.empty?; y << x; x }', '{ |x| y << x; raise Boom, "in block" }', '{ |x| raise Boom, "third" if (k += 1) > 2; x }',
            '{ |*x| y << x; x }', '{ |x, | y << x; x }', '{ |a, (b, c), *d| y << [a, b, c, d]; a }', '{ y << 0; nil }', '{ y << it; it }', '{ y << _1; _1 }',
            '&:to_s', '&:nope', '&:itself', '&ToProc.new(1)', '&nil', '&lambda { |x| y << x; x }', '&lambda { |a, b| y << [a, b]; a }', '&3', '&proc { |a, b| y << [a, b]; b }']
    list += ["{ |x| y << x; #{mutation} if (k += 1) < 3; x }"] * 5 if mutation
    pick(list)
  end

  def b_map = log('x', 'x', pick(MAPS))
  def b_test = log('x', 'x', pick(TESTS))
  def b_order = log('a, b', '[a, b]', pick(ORDERS))
  def b_key = log('x', 'x', pick(KEYS))
  # For sorting: which pairs are compared, and in what order equal ones end up, is up to the implementation.
  # So these keep no log, and only equal values tie.
  def b_cmp
    return pick(['{ |a, b| raise Boom, "in block" }', '{ |a, b| break 7 }', '{ |a, b| nil }', '{ |a, b| "x" }', '{ next 0.0 / 0 }', '&3', '&:<=>']) if chance(0.15)
    "{ |a, b| #{pick(['a <=> b', 'b <=> a', 'a.to_s <=> b.to_s', 'b.to_s <=> a.to_s', '(a <=> b).to_f', '[a.to_s, 1] <=> [b.to_s, 1]'])} }"
  end
  def b_relation = "{ |a, b| #{pick(['(a.to_s.size - b.to_s.size).abs < 1', 'a.class == b.class', 'a == b', 'true'])} }"
  def b_sortkey = log('x', 'x', pick(['x.to_s', '-x', 'x', 'x.inspect', '[x.to_s, 1]', 'x.to_s.reverse', 'x.to_s + "a"']))
  def b_fold = log('a, b', '[a, b]', pick(FOLDS))
  def b_pair = log('a, b', '[a, b]', pick(['b', 'a', '[a, b]', '[b, a]', 'b == 1', 'a.to_s > "b"', 'nil', '!b', '(k += 1).even?', 'a.to_s + b.to_s']))
  def b_topair = log('x', 'x', pick(['[x, 1]', '[x.to_s, x]', '[k += 1, x]', 'x', '[x]', '[x, 1, 2]', 'nil', 'ToAry.new([x, 0])']))
  def b_none = pick(['{ y << 1; 4 }', '{ |*a| y << a; nil }', '{ k += 1 }', '{ |x| y << x; [x] }', '{ "s" }'])
  def b_conflict = log('a, b, c', '[a, b, c]', pick(%w[b c a nil [b,c]]))
  # binary search: a test that turns once, or a comparison
  def b_bs = log('x', 'x', pick(["x >= #{rng.rand(-2..12)}", "#{rng.rand(-2..12)} <=> x", 'true', 'false', 'nil', "(#{rng.rand(-2..12)} - x).to_f", '"x"', '0']))
  # for methods that would go on for ever
  def b_until = "{ |x| y << x; break #{pick(%w[7 x nil])} if (k += 1) > #{rng.rand(1..5)}; #{pick(%w[x nil false])} }"
end

module Pools
  # A format string and arguments that suit it, as source text: ['"%05d"', ['42']]
  def format_call
    return pick([['"%d"', ['nil']], ['"%d"', ['"x"']], ['"%d"', []], ['"%z"', ['1']], ['"%"', ['1']], ['"%5"', ['1']], ['"%<a>d"', ['{b: 1}']], ['"%<a>d %d"', ['{a: 1}']], ['"%1$s %s"', ['1', '2']], ['"%2$s"', ['1']], ['"%.0f"', ['"y"']], ['"%f"', ['nil']],
                 ['"%c"', ['""']], ['"%c"', ['-1']], ['"%x"', ['1.5']], ['"%d"', ['Float::NAN']], ['"%s"', []], ['"%-+ 05d"', ['3']], ['"%{a}"', ['{}']], ['"%{a}%%"', ['{a: nil}']], ['"%d"', ['[1]']], ['"%d %d"', ['1']], ['"%"', []], ['"%\n"', []], ['"%s"', ['Plain.new']], ['"%.99999999999d"', ['1']]]) if chance(0.17)
    if chance(0.12)
      type = pick(%w[d s x f])
      return ["\"%<a>#{pick(['', '5', '-6', '05'])}#{type} %{b}\"", ["{a: #{type == 's' ? k_elem : pick(%w[1 2.5 300])}, b: #{k_elem}}"]]
    end
    args = []
    text = Array.new(rng.rand(1..3)) do
      type = pick(%w[d d i u s s p x X o b B f f e E g G a c])
      star = chance(0.08)
      args << rng.rand(-8..9).to_s if star
      args << case type
              when 'd', 'i', 'u', 'x', 'X', 'o', 'b', 'B' then chance(0.85) ? k_int : pick(%w[2.9 "12" 7r -3.5 "0x1f" 1e20])
              when 's' then pick([k_word, k_text, k_elem, ':sym', 'nil'])
              when 'p' then k_elem
              when 'c' then pick(%w[65 "z" 233 "hello" 128512])
              else chance(0.8) ? k_float : pick(%w[1 "2.5" 1/3r 2**70 0]).then { it == '1/3r' ? '(1/3r)' : it } end
      flags = chance(0.5) ? Array.new(rng.rand(1..2)) { pick(['-', '+', ' ', '0', '#']) }.uniq.join : ''
      width = star ? '*' : pick(['', '', '', rng.rand(1..14)])
      precision = chance(0.35) && type != 'c' ? ".#{rng.rand(0..8)}" : ''
      "%#{flags}#{width}#{precision}#{type}"
    end.join(pick(['|', ' ', ', ', '%%']))
    ["\"#{text}\"", args]
  end
end
