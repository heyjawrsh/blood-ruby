ROUNDING = <<~S
  ceil floor truncate: | digits
  round: | digits | digits half:half | half:half
S

ClassSpec.define 'Integer' do
  many '+', '-', '*', '/', '%', '**', 'divmod', '<=>', 'to_s'
  recv { k_int }
  kind('shift') { chance(0.85) ? rng.rand(-70..130).to_s : pick(%w[1.5 nil ToInt.new(3) "1" 0 2.9]) }
  kind('power') { chance(0.8) ? rng.rand(-4..14).to_s : pick(%w[0.5 -0.5 2r 1/2r 2**64 0 1i nil "2" Coerce.new(2) Float::NAN]).then { it == '1/2r' ? '(1/2r)' : it } }
  kind('modulus') { chance(0.85) ? pick([rng.rand(1..10**6), rng.rand(-50..-1), 1, 7, '2**64', '10**30']).to_s.then { it.start_with?('-') ? "(#{it})" : it } : pick(%w[0 1.5 nil 2r "3"]) }
  kind('bits') { chance(0.88) ? k_int : pick(%w[1.5 nil "1" 1r ToInt.new(3) Coerce.new(6) :a]) }
  kind('bit') { chance(0.8) ? rng.rand(-3..70).to_s : pick(%w[2**64 -2**64 ToInt.new(1) 1.9 nil "1" (0..3) (2..) (..3) (1...4) (3..1) (-2..2)]) }
  kind('radix') { chance(0.8) ? rng.rand(2..36).to_s : pick(%w[0 1 37 -2 2**64 nil 10.5 ToInt.new(16) "2"]) }
  kind('base') { chance(0.8) ? pick([rng.rand(2..300).to_s, '10', '2**40', '2**70']) : pick(%w[0 1 -1 1.5 nil "2" ToInt.new(10)]) }
  kind('limit') { chance(0.88) ? rng.rand(-6..9).to_s : pick(%w[3.5 -2.5 2**64 -2**64 nil "3" 5r Float::INFINITY Float::NAN Coerce.new(2)]) }
  kind('enc') { pick(%w["UTF-8" Encoding::UTF_8 "ASCII-8BIT" "US-ASCII" "nope" nil 1 Encoding::BINARY]) }
  kind('eps') { pick(%w[0.1 0.001 1/100r 1 0 nil 0.3 -0.1 "x"]).then { it.include?('/') ? "(#{it})" : it } }
  recv_for('times') { chance(0.9) ? rng.rand(-1..6).to_s : '3' }
  recv_for('upto downto') { rng.rand(-4..8).to_s }
  recv_for('chr ord', *%w[65 0 97 127 128 200 255 256 233 26085 128512 1114111 1114112 -1 2**64 55296 57343 57344 10 27])
  recv_for('digits') { chance(0.88) ? k_int.delete('()-') : '-5' }

  sigs <<~S
    .sqrt: int | nat | float
    .try_convert: any | int
    % * + - / < <= <=> == === > >= div divmod fdiv modulo remainder: operand
    & | ^ allbits? anybits? nobits?: bits
    << >>: shift
    ** : power
    pow: power | nat modulus | int modulus
    []: bit | bit bit
    -@ ~ abs bit_count bit_length denominator even? integer? magnitude next numerator odd? ord pred size succ to_f to_i to_int to_r zero?:
    ceildiv: int | operand
    chr: | enc
    coerce: operand
    digits: | base
    gcd lcm gcdlcm: @3 int | @2 nat | any
    inspect to_s: | radix
    rationalize: | eps
    upto downto: limit &until
    times: &map!
  S
  sigs ROUNDING

  hand '+', <<~'C'
    2**62 + 2**62
    (2**63 - 1) + 1
    -2**63 + -1
    1 + 0.5
    1 + 1/2r
    1 + 2i
  C
  hand '>>', <<~'C'
    1 >> 2**64
    -1 >> 2**64
    0 >> -2**64
    (2**70) >> 69
  C
  hand '<<', <<~'C'
    0 << 2**64
    1 << -2**64
    1 << 64
    (-1) << 63
  C
  hand '-', <<~'C'
    -2**63 - 1
    2**64 - 2**64
    2**64 - (2**64 - 1)
  C
  hand '*', <<~'C'
    2**32 * 2**31
    (-2**63) * -1
    3**50 * 3**50
    0 * -0.0
    0 * Float::INFINITY
  C
  hand '/', <<~'C'
    (-2**63) / -1
    -7 / 2
    7 / -2
    7 / 0
    7 / 0.0
    0 / 0.0
    2**70 / 2**69
  C
  hand '%', <<~'C'
    -7 % 3
    7 % -3
    7 % 0
    7 % 0.0
    5 % Float::INFINITY
    -5 % Float::INFINITY
    (-2**63) % -1
  C
  hand '**', <<~'C'
    2 ** -2
    0 ** -1
    0 ** 0
    (-8) ** (1.0 / 3)
    2 ** 0.5
    4 ** (1/2r)
    10 ** 100
    (-1) ** (2**64)
    1 ** (2**64)
  C
  hand '==', <<~'C'
    2**64 == 2.0**64
    2**53 + 1 == 2.0**53
    1 == 1r
    1 == Same.new(1)
  C
  hand '<=>', <<~'C'
    2**64 <=> Float::INFINITY
    1 <=> nil
    1 <=> Coerce.new(2)
    (2**53 + 1) <=> 2.0**53
  C
  hand '<=', <<~'C'
    1 <= nil
    1 <= "a"
    1 <= Float::NAN
  C
  hand 'pow', <<~'C'
    2.pow(100, 7)
    2.pow(-1, 7)
    2.pow(3, 0)
    (2**70).pow(2**70, 1000)
    3.pow(2, 1.0)
  C
  hand '[]', <<~'C'
    0b1101[0..2]
    0b1101[1, 2]
    (-1)[100]
    5[-1]
    (2**70)[70]
    0b1101[..2]
    0b1100[..1]
  C
  hand 'round', <<~'C'
    25.round(-1, half: :even)
    25.round(-1, half: :up)
    25.round(-1, half: :down)
    (-25).round(-1, half: :even)
    15.round(-1)
    (10**30 + 5).round(-1)
    1.round(half: "zork")
  C
  hand 'upto', <<~'C'
    1.upto(3) { |x| y << x }
    1.upto(3).size
    1.upto(3).to_a
    1.upto(2.5).to_a
    3.upto(1).to_a
    (2**62 - 1).upto(2**62 + 1) { |x| y << x }
  C
  hand 'downto', <<~'C'
    3.downto(1) { |x| y << x }
    3.downto(1).size
    3.downto(1).to_a
    1.downto(1.5).to_a
  C
  hand 'times', <<~'C'
    3.times { |x| y << x }
    0.times.size
    (2**64).times.size
    3.times.map { |x| x * 2 }
  C
  hand 'coerce', <<~'C'
    1.coerce(2.5)
    1.coerce("2")
    1.coerce("x")
    1.coerce(nil)
    1.coerce(2**64)
  C
  hand 'to_f', <<~'C'
    (2**1024).to_f
    (2**1023).to_f
    (-(2**1024)).to_f
    (2**53 + 1).to_f
    (2**64 + 1).to_f
  C
  hand '.sqrt', <<~'C'
    Integer.sqrt(24)
    Integer.sqrt(10**40)
    Integer.sqrt(-1)
    Integer.sqrt(2**64 - 1)
    Integer.sqrt(4.9)
    Integer.sqrt(nil)
  C
end

ClassSpec.define 'Float' do
  many 'to_s', 'round', 'floor', 'ceil', '%', 'divmod'
  recv { k_float }
  kind('power') { chance(0.8) ? pick([rng.rand(-4..12).to_s, k_float]) : pick(%w[2r (1/2r) 2**64 1i nil "2" Coerce.new(2)]) }
  kind('eps') { chance(0.85) ? pick(%w[0.1 0.001 0.3 (1/100r) 1 1e-10 0.01]) : pick(%w[0 nil -0.1 "x" Float::NAN]) }
  sigs <<~S
    % * + - / < <= <=> == === > >= divmod eql? fdiv modulo quo coerce: operand
    ** : power
    -@ abs angle arg denominator finite? hash infinite? inspect magnitude nan? negative? next_float numerator phase positive? prev_float to_f to_i to_int to_r to_s zero?:
    rationalize: | eps
  S
  sigs ROUNDING
  shape 'hash'

  hand 'hash', <<~'C'
    1.0.hash == 1.0.hash
    0.0.hash == -0.0.hash
    1.0.eql?(1)
    {1.0 => 2}[1]
    {0.0 => 1}[-0.0]
  C
  hand 'to_s', <<~C
    1e15.to_s
    1e16.to_s
    123456789012345680.0.to_s
    0.0001.to_s
    0.00001.to_s
    1e-7.to_s
    5e-324.to_s
    1.7976931348623157e308.to_s
    100.0.to_s
    0.1.+(0.2).to_s
    1e23.to_s
    9007199254740993.0.to_s
  C
  hand 'round', <<~C
    2.5.round
    3.5.round
    -2.5.round
    2.5.round(half: :even)
    2.5.round(half: :down)
    1.005.round(2)
    2.675.round(2)
    1e300.round(2)
    1.5.round(400)
    12345.678.round(-2)
    0.5.round(half: "up")
    Float::NAN.round
    Float::INFINITY.round
    Float::NAN.round(2)
    Float::INFINITY.round(-2)
    1.15.round(1, half: :even)
    5.015.round(2)
    10.0.round(-1)
    15.0.round(-1, half: :even)
    0.1.round(3)
    42.0.round(308)
  C
  hand 'floor', <<~'C'
    0.1.floor(20)
    -0.1.floor(1)
    12345.678.floor(-2)
    291.4.floor(1)
    1e20.floor
  C
  hand 'ceil', <<~'C'
    0.1.ceil(20)
    12345.678.ceil(-2)
    291.4.ceil(1)
    -0.5.ceil
  C
  hand 'to_i', <<~'C'
    1e20.to_i
    Float::NAN.to_i
    -1.9.to_i
    1e300.to_i
    -Float::INFINITY.to_i
  C
  hand '%', <<~'C'
    -7.5 % 2
    7.5 % -2
    1.0 % 0
    -0.0 % 1
    1.0 % Float::INFINITY
    -1.0 % Float::INFINITY
    6.0 % 0.1
  C
  hand 'divmod', <<~'C'
    7.5.divmod(2)
    -7.5.divmod(2)
    1.0.divmod(0)
    Float::NAN.divmod(1)
    1e300.divmod(1e-10)
  C
  hand 'rationalize', <<~'C'
    0.333.rationalize
    0.3.rationalize(0.05)
    3.14.rationalize(0.01)
    1.0.rationalize
    0.1.to_r
  C
  hand '==', <<~'C'
    Float::NAN == Float::NAN
    0.0 == -0.0
    2.0**64 == 2**64
    1.0 == Same.new(1.0)
  C
  hand '<=>', <<~'C'
    Float::NAN <=> 1
    1.0 <=> nil
    Float::INFINITY <=> 2**2000
    -Float::INFINITY <=> -2**2000
    Float::INFINITY <=> Float::INFINITY
  C
end

ClassSpec.define 'Rational' do
  plain_allows(/(?<=\d)[ri]\b|\b(?:Rational|Complex)(?=\()/)
  recv { k_rat }
  kind('power') { chance(0.8) ? rng.rand(-6..8).to_s : pick(%w[0.5 2r (1/2r) 2**64 -2**64 1i nil "2" Coerce.new(2)]) }
  kind('eps') { chance(0.85) ? pick(%w[0.1 0.01 (1/100r) 1 (1/3r) 0.3]) : pick(%w[0 nil "x" Float::NAN]) }
  recv_for('**') { chance(0.8) ? k_rat : pick(%w[0r 1r (-1r) 1/1r]) }
  sigs <<~S
    * + - / <=> == fdiv quo coerce: operand
    ** : power
    -@ abs denominator hash inspect magnitude negative? numerator positive? to_f to_i to_r to_s marshal_dump:
    rationalize: | eps
  S
  sigs ROUNDING
  shape 'hash'

  hand 'hash', <<~'C'
    (1/2r).hash == (2/4r).hash
    (1/2r).hash == (1/3r).hash
    (1/2r).eql?(0.5)
    1r.eql?(1)
    {(1/2r) => 3}[2/4r]
  C
  hand '**', <<~'C'
    (1/2r) ** 2
    (1/2r) ** -2
    0r ** -1
    (1/2r) ** 0.5
    (4r) ** (1/2r)
    1r ** (2**64)
    (-1r) ** (2**64 + 1)
    (1/2r) ** (2**64)
  C
  hand '/', <<~'C'
    1r / 0
    1r / 0.0
    (1/2r) / 3
    (1/2r) / (1/2r)
  C
  hand 'round', <<~'C'
    (5/2r).round
    (5/2r).round(half: :even)
    (-5/2r).round
    (22/7r).round(2)
    (12345/10r).round(-2)
    (5/2r).round(half: :nope)
  C
  hand 'to_f', <<~'C'
    (1/3r).to_f
    Rational(10**400, 10**399).to_f
    Rational(1, 10**400).to_f
    Rational(2**60 + 1, 2**60).to_f
  C
  hand 'rationalize', <<~'C'
    (3333/10000r).rationalize(1/100r)
    (311/100r).rationalize(0.01)
  C
end

ClassSpec.define 'Complex' do
  plain_allows(/(?<=\d)[ri]\b|\b(?:Rational|Complex)(?=\()/)
  recv { chance(0.9) ? k_cpx : pick(['Complex(Float::NAN, 1)', 'Complex(Float::INFINITY, -1)', 'Complex(0.0, -0.0)', 'Complex(-0.0, -0.0)', 'Complex(1, Float::INFINITY)', 'Complex(3, 0)', 'Complex(1/2r, 3)', 'Complex(1e200, 1e200)']) }
  recv_for('to_f to_i to_r rationalize') { chance(0.75) ? "Complex(#{k_real}, 0)" : k_cpx }
  kind('operand') { chance(0.4) ? k_cpx : k_operand }
  kind('power') { chance(0.75) ? pick([rng.rand(-4..6).to_s, '0.5', '2r', '(1/2r)', '(1+1i)', '0', '2.0']) : pick(%w[nil "2" Coerce.new(2) :a]) }
  kind('part') { chance(0.88) ? k_real : pick(%w[nil "1" 1i Complex(1,0) :a Coerce.new(1)]) }
  kind('eps') { pick(%w[0.1 0.01 (1/100r) 1 nil]) }
  sigs <<~S
    .polar .rect .rectangular: part | part part
    * + - / <=> == quo fdiv coerce eql?: operand
    ** : power
    -@ abs abs2 angle arg conj conjugate denominator finite? hash imag imaginary infinite? inspect magnitude numerator phase polar real real? rect rectangular to_c to_f to_i to_r to_s marshal_dump:
    rationalize: | eps
  S
  shape 'hash'

  hand 'hash', <<~'C'
    (1+2i).hash == (1+2i).hash
    (1+2i).hash == (1+3i).hash
    {(1+2i) => 3}[1+2i]
  C
  hand 'eql?', <<~'C'
    (1+2i).eql?(1+2i)
    (1+2i).eql?(1.0+2i)
    Complex(1, 0).eql?(1)
  C
  hand '==', <<~'C'
    Complex(1, 0) == 1
    Complex(1, 0.0) == 1
    (1+2i) == Same.new(1)
  C
  hand '<=>', <<~'C'
    Complex(1, 0) <=> 2
    (1+2i) <=> 2
    Complex(1, 0) <=> Complex(3, 0)
    Complex(1, 0) <=> nil
  C
  hand '/', <<~'C'
    (1+2i) / 0
    (1+2i) / 0.0
    (1+2i) / (3+4i)
    (1+2i) / 2
    (1.0+2i) / (3+4i)
  C
  hand '**', <<~'C'
    (1+2i) ** 0
    0i ** -1
    (1+2i) ** 0.5
    1i ** 2
    (1+2i) ** (1+1i)
    (1+2i) ** -2
    Complex(0, 0) ** 2
    Complex(0, 0) ** (1+1i)
  C
  hand 'to_s', <<~'C'
    Complex(1, -2).to_s
    Complex(1, -0.0).to_s
    Complex(1, Float::NAN).to_s
    Complex(1, Float::INFINITY).to_s
    Complex(1/2r, 3/4r).to_s
    Complex(1/2r, 3/4r).inspect
  C
  hand 'to_i', <<~'C'
    (1+2i).to_i
    Complex(1, 0.0).to_i
    Complex(1.5, 0).to_i
  C
  hand '.polar', <<~'C'
    Complex.polar(1, Math::PI)
    Complex.polar(1, Math::PI / 2)
    Complex.polar(2)
    Complex.polar(-1, 0)
    Complex.polar(3, 0)
    Complex.polar(1, 2).polar
  C
end

ClassSpec.define 'Numeric' do
  many 'step'
  helper 'Num', 'class Num < Numeric; attr_reader :v; def initialize(v); @v = v; end; def coerce(o); [Num.new(o), self]; end; def inspect; "Num(#{@v.inspect})"; end; ' \
                'def w(o); Num === o ? o.v : o; end; def <=>(o); @v <=> w(o); end; def ==(o); @v == w(o); end; def +(o); Num.new(@v + w(o)); end; def -(o); Num.new(@v - w(o)); end; ' \
                'def *(o); Num.new(@v * w(o)); end; def /(o); Num.new(@v / w(o)); end; def %(o); Num.new(@v % w(o)); end; def -@; Num.new(-@v); end; def <(o); @v < w(o); end; def >(o); @v > w(o); end; ' \
                'def to_f; @v.to_f; end; def to_i; @v.to_i; end; def to_r; @v.to_r; end; def floor(*a); @v.floor(*a); end; def to_s; "n" + @v.to_s; end; end'
  helper 'Bare', 'class Bare < Numeric; def inspect; "Bare"; end; end'
  # a subclass of its own, and the numbers for methods they inherit
  recv { r = rng.rand; r < 0.5 ? "Num.new(#{pick([k_small, k_small, '2.5', '-0.0', '(7/2r)', '0', '-3', '2**64'])})" : r < 0.62 ? 'Bare.new' : r < 0.75 ? k_int : r < 0.9 ? k_float : k_rat }
  recv_for('step') { pick([rng.rand(-3..4).to_s, rng.rand(-3..4).to_s, '1.0', '0.5', '(1/2r)', '2**64', 'Num.new(1)']) }
  kind('operand') { chance(0.35) ? "Num.new(#{pick(%w[1 2 0 -3 2.5])})" : k_operand }
  kind('limit') { chance(0.85) ? pick([rng.rand(-6..9).to_s, '3.5', 'nil', '2.0', '(7/2r)']) : pick(%w["3" Float::INFINITY Float::NAN 2**64 Num.new(3) :a]) }
  kind('by') { chance(0.82) ? pick(%w[1 2 -1 0.5 -0.5 3 (1/2r) 1.0]) : pick(%w[0 0.0 nil "1" Float::INFINITY :a Num.new(1)]) }
  kind('freeze') { pick(%w[true false nil 1 :a]) }
  sigs <<~S
    % <=> div divmod eql? fdiv modulo quo remainder coerce: operand
    +@ -@ abs abs2 angle arg conj conjugate denominator dup finite? i imag imaginary infinite? integer? magnitude negative? nonzero? numerator phase polar positive? real real? rect rectangular to_c to_int zero?:
    ceil floor truncate round: | digits
    clone: | freeze:freeze
    step: limit &until | limit by &until | by:by &until | by:by to:limit &until | limit by >.inspect | limit by >.size | limit by >.first(4) | by:by to:limit >.first(4) | by:by >.first(3) | by:by to:limit >.size | limit | by:by
    singleton_method_added: sym
  S

  hand 'step', <<~C
    1.step(10, 3) { |x| y << x }
    1.step(10, 3).to_a
    10.step(1, -3).to_a
    1.0.step(2.0, 0.1).to_a
    1.0.step(2.0, 0.1) { |x| y << x }
    1.step(by: 2, to: 6).to_a
    1.step(by: 2, to: 6).size
    1.step(3, 0)
    1.step(3, 0) { break }
    1.step(by: 0) { |x| y << x; break if y.size > 2 }
    1.step(by: -1).first(3)
    1.step { |x| y << x; break if x > 3 }
    1.step(3, "a") { |x| y << x }
    1.step(3, 1, by: 2)
    1.step(3, to: 4)
    1.step(nil, 2).first(2)
    1.step(10, 4) == 1.step(10, 4)
    1.step(10, 4).class
    1.step(10, 4).last
    1.step(10, 4).last(2)
    Num.new(1).step(Num.new(3)) { |x| y << x }
  C
  hand 'coerce', <<~'C'
    Num.new(1) + 1
    1 + Num.new(1)
    Bare.new + 1
    1 + Bare.new
    1 < Bare.new
    Bare.new.coerce(Bare.new)
    Bare.new.coerce(1)
  C
  hand 'singleton_method_added', <<~'C'
    r = Num.new(1); def r.foo; 1; end
    r = 1; def r.foo; 1; end
  C
  hand 'clone', <<~'C'
    1.clone(freeze: false)
    1.clone(freeze: true)
    1.5.clone
    Bare.new.clone.frozen?
    Bare.new.dup.frozen?
  C
  hand 'integer?', <<~'C'
    Bare.new.integer?
    Num.new(1).integer?
    1.0.integer?
  C
end

ClassSpec.define 'NilTrueFalse' do
  owners 'NilClass', 'TrueClass', 'FalseClass'
  few 'inspect', 'nil?', 'to_a', 'to_c', 'to_f', 'to_h', 'to_i', 'to_r', 'to_s', 'rationalize'
  recv_of 'NilClass', 'nil'
  recv_of 'TrueClass', 'true'
  recv_of 'FalseClass', 'false'
  kind('eps') { pick(%w[0.1 1 nil "x" 1r]) }
  sigs <<~S
    & | ^ == === =~: any
    inspect nil? to_a to_c to_f to_h to_i to_r to_s:
    rationalize: | eps
  S
  hand 'to_s', <<~'C'
    nil.to_s.frozen?
    nil.to_s.equal?(nil.to_s)
    true.to_s.frozen?
    false.to_s.frozen?
    NilClass.new
    TrueClass.new
    FalseClass.allocate
  C
  hand 'to_h', <<~'C'
    nil.to_h { |x| y << x }
  C
  hand '===', <<~'C'
    NilClass === nil
    TrueClass === true
  C
end

ClassSpec.define 'Comparable' do
  calls 120
  # objects whose only method of their own is <=>, and String, which leaves most of these to the module
  recv { chance(0.85) ? "Cmp.new(#{rng.rand(-3..5)})" : pick(['Cmp.new("b")', 'Cmp.new(2.5)', 'NoCmp.new', '"b"', 'Cmp.new(nil)', 'Cmp.new(Float::NAN)', '3', '2.5']) }
  kind('other') { chance(0.82) ? "Cmp.new(#{rng.rand(-3..5)})" : pick(['1', '2', 'nil', '"b"', 'NoCmp.new', '2.5', 'Object.new', 'Cmp.new("a")', 'Float::NAN']) }
  kind('range') { a, b = rng.rand(-3..3), rng.rand(-1..5); pick(["Cmp.new(#{a})..Cmp.new(#{b})", "(#{a}..#{b})", "(Cmp.new(#{a})..)", "(..Cmp.new(#{b}))", '(1...3)', '(nil..nil)', '(1...)', '3', '(...3)']) }
  sigs <<~S
    < <= > >= ==: other
    between?: other other
    clamp: other other | other other | range | =nil other | other =nil
  S
  hand '==', <<~'C'
    r = Cmp.new(1); r == r
    NoCmp.new == NoCmp.new
    r = NoCmp.new; r == r
  C
  hand 'clamp', <<~'C'
    1.clamp(2, 3)
    1.clamp(3, 2)
    5.clamp(..3)
    5.clamp(1...3)
    1.5.clamp(1, 2)
    "b".clamp("c", "d")
    1.clamp(nil, nil)
    1.clamp(nil, 0)
  C
  hand '<', <<~'C'
    Cmp.new(1) < nil
    Cmp.new(1) < Cmp.new("a")
    "a" < 1
    "a" < "b"
  C
end

ClassSpec.define 'Random' do
  calls 100
  owners 'Random', 'Random::Base', 'Random::Formatter'
  makes 'Random'
  recv { "Random.new(#{pick([rng.rand(0..10**6), 0, 1, 42, '2**64', '2**200', -1, '-2**70', 7.9])})" }
  kind('other') { chance(0.7) ? "Random.new(#{pick([0, 1, 42])})" : k_any }
  kind('seed') { chance(0.85) ? pick([rng.rand(0..10**9).to_s, '0', '1', '2**32', '2**64', '-5', '2**700']) : pick(%w[1.9 nil "1" ToInt.new(4) :a]) }
  kind('limit') do
    chance(0.88) ? pick([rng.rand(1..1000).to_s, '1', '2**32', '2**64', '10**30', '1.0', '2.5', "(1..#{rng.rand(2..50)})", '(1...3)', '(1.0..2.0)', '(1.0...2.0)', '(-5..5)', '(0..2**70)', '1e10', '2**31']) :
      pick(%w[0 -1 nil "1" (3..1) (1..) 0.0 -1.5 ToInt.new(5) (1...1) ("a".."b") Float::NAN Float::INFINITY :a 1r])
  end
  kind('count') { chance(0.85) ? rng.rand(0..12).to_s : pick(%w[-1 nil "1" 1.9 ToInt.new(3)]) }
  sigs <<~S
    == : other
    rand random_number: | limit | limit
    bytes: count
    seed:
    initialize: seed | seed
    initialize_copy: other
    .bytes .urandom: count
    .rand: | limit
    .random_number: | limit
    .srand: seed
  S
  # these draw from the shared generator, which has another seed in every process
  shape '.rand', '.random_number', '.bytes', '.urandom', '.new_seed', '.seed'
  only_by_hand '.srand', '.new_seed', '.seed'

  # only fixed seeds give the same numbers twice
  hand 'rand', <<~C
    r = Random.new(42); [r.rand, r.rand, r.rand]
    r = Random.new(42); [r.rand(10), r.rand(10), r.rand(2**40), r.rand(2**100)]
    r = Random.new(42); [r.rand(1.5), r.rand(1..6), r.rand(1.0..2.0), r.rand(1.0...2.0)]
    r = Random.new(42); 700.times { r.rand }; r.rand
    r = Random.new(2**100); [r.rand, r.bytes(3), r.rand(5)]
    r = Random.new(3); s = r.dup; [r.rand, s.rand, r == s]
    Random.new(5) == Random.new(5)
    Random.new.rand.class
    Random.new.seed.class
    Array.new(20) { Random.rand(3) }.all? { |x| x < 3 }
  C
  hand 'bytes', <<~'C'
    r = Random.new(42); [r.bytes(5), r.bytes(1), r.rand]
  C
  hand '.srand', <<~C
    Random.srand(5); Random.seed
    Random.srand(5); Random.srand(6)
    Random.srand(5); [Random.rand, Random.rand(10), Random.bytes(2)]
    Random.srand(5); [Kernel.rand, [1, 2, 3, 4].shuffle, [1, 2, 3, 4].sample]
    srand(5); [rand, rand(10)]
    Random.srand.class
    Random.srand("x")
    Random.srand(1.9); Random.seed
    Random.srand(nil)
  C
  hand '.new_seed', <<~'C'
    Random.new_seed.class
    Random.new_seed == Random.new_seed
    Random.new_seed.between?(0, 2**128)
    Random.new_seed(1)
  C
  hand '.seed', <<~'C'
    Random.seed.class
    Random.srand(9); Random.seed
    Random.seed(1)
  C
  hand '.urandom', <<~'C'
    Random.urandom(4).size
    Random.urandom(4).encoding
  C
  hand '.bytes', <<~'C'
    Random.bytes(4).size
    Random.bytes(4).encoding
  C
end
