ClassSpec.define 'KernelConvert' do
  calls 150
  owners 'Kernel'
  names 'Integer', 'Float', 'String', 'Array', 'Hash', 'Rational', 'Complex', 'format', 'sprintf'
  functions true
  helper 'ToI', 'class ToI; def initialize(v); @v = v; end; def to_i; @v; end; def inspect; "ToI(#{@v.inspect})"; end; end'
  helper 'ToA', 'class ToA; def initialize(v); @v = v; end; def to_a; @v; end; def inspect; "ToA(#{@v.inspect})"; end; end'
  helper 'ToC', 'class ToC; def to_c; 1i; end; def inspect; "ToC"; end; end'
  recv 'nil'
  kind('digits') do
    n = rng.rand(0..10**rng.rand(1..22)).to_s
    pick(["\"#{n}\"", "\"-#{n}\"", "\" #{n}\\n\"", "\"#{n[0]}_#{n}\"", "\"0x#{rng.rand(1 << 40).to_s(16)}\"", "\"0b#{rng.rand(1 << 20).to_s(2)}\"", "\"0o#{rng.rand(1 << 20).to_s(8)}\"", "\"0#{rng.rand(1 << 20).to_s(8)}\"", "\"#{n}x\"", '"0x"', '"1__0"', '"_1"', '"1_"', '""', '" "', '"09"', '"0b12"', '"z"',
          '"- 1"', '"--1"', '"+5"', '"1e5"', '"1.5"', '"0d19"', '"1\0"', '"\u0661"', '"0X1f"', '"-0x1f"', '"1 2"', '"0_8"', '"12".encode("UTF-16LE")'])
  end
  kind('based') { b = pick([2, 3, 8, 10, 16, 36]); n = rng.rand(0..10**12).to_s(b); pick(["\"#{n}\", #{b}", "\"#{n}\", #{b}", "\"-#{n}\", #{b}", "\"0x#{n}\", 16", "\"0b#{n}\", 2", "\"#{n}\", 2", "\"z\", 36", '"12", 1', '"12", 37', '"12", -8', '"0x1f", 0', '"017", 0', '"0x1f", 8', '12, 16', '"12", nil', '"12", "8"', '"12", ToInt.new(8)', '"0b11", 16', '1.5, 10', 'nil, 10', '"9", 8', '"12", 2**64']) }
  kind('intable') { chance(0.85) ? pick([k_int, k_float, k_rat, k_cpx]) : pick(['nil', '[]', ':a', 'ToInt.new(3)', 'ToI.new(4)', 'ToInt.new("x")', 'ToI.new("x")', 'ToStr.new("12")', 'Object.new', 'true', 'Time.at(5)', 'ToF.new(1.0)']) }
  kind('decimals') do
    f = (rng.rand * 10**rng.rand(-3..9)).round(rng.rand(1..10))
    pick(["\"#{f}\"", "\"-#{f}\"", "\"#{f}e#{rng.rand(-30..30)}\"", "\" #{f} \"", "\"#{rng.rand(1000)}\"", '"1."', '".5"', '"1e"', '"1e5"', '"1_0.5"', '"1__0.5"', '"0x1.8p3"', '"0x1F"', '"0x"', '"Infinity"', '"NaN"', '""', '"1.5x"', '"1e400"', '"-0"', '"1.e5"', '"1.5\0"', '"5e-325"', '"1_"', '"1e1_0"', '"."', '"0x1p"', '"2.2250738585072011e-308"', '"1.7976931348623159e308"', '"+.5"', '"1,5"'])
  end
  kind('ratio') { a, b = rng.rand(-99..99), rng.rand(1..99); pick(["\"#{a}/#{b}\"", "\"#{a}.#{b}\"", "\" #{a}/#{b} \"", "\"#{a}.#{b}/#{b}\"", "\"#{a}e#{rng.rand(-9..9)}\"", '"1/0"', '"1/"', '"/2"', '"1/2x"', '""', '"x"', '"1_0/3"', '"1.2.3"', '"0.75"', '"1/3.5"', '"1 / 2"', '"1/-2"']) }
  kind('cplx') { a, b = rng.rand(-9..9), rng.rand(0..9); pick(["\"#{a}+#{b}i\"", "\"#{a}-#{b}i\"", "\"#{b}i\"", '"i"', '"-i"', "\"#{a}.5+1/2i\"", '"1@2"', '"1+"', '"1+2"', '"x"', '""', '"1+2ix"', '"1e2i"', '" 1+2i "', '"1+2j"', '"i1"', '"3"']) }
  kind('part') { chance(0.85) ? k_num : pick(['nil', '"1"', '"1/2"', ':a', 'Object.new', 'ToR.new(2r)', 'ToInt.new(2)', 'ToF.new(1.5)', '"x"']) }
  kind('nothrow') { pick(%w[false false true nil 1]) }
  kind('formatted') { f, a = format_call; "NAME(#{[f, *a].join(', ')})" }
  kind('thing') { pick([k_any, k_elem, k_float, k_int, 'ToS.new("s")', 'ToS.new(3)', 'ToS.new(nil)', 'ToStr.new("t")', 'BasicObject', '(1..3)', '{a: 1, b: [2]}', 'nil', '[nil]', 'ToA.new([1])', 'ToA.new(3)', 'ToA.new(nil)', 'ToAry.new([1])', 'Pt2.new(1, 2)', '[[1, 2]]', '"a\nb"', 'Str.new("q")', 'Each.new(1, 2)', ':sym', 'Time.at(0).utc']) }
  helper 'Pt2', 'Pt2 = Struct.new(:x, :y)'
  sigs <<~'S'
    Integer: @3 digits | digits exception:nothrow | @2 based | intable | intable exception:nothrow
    Float: @3 decimals | decimals exception:nothrow | intable | intable exception:nothrow
    String: thing | thing | any
    Array: thing | thing | enum
    Hash: hash | hashy | any
    Rational: @2 ratio | ratio exception:nothrow | part | part part | part part exception:nothrow | ratio part
    Complex: @2 cplx | cplx exception:nothrow | part | part part | part part exception:nothrow | cplx part
    format: !formatted
    sprintf: !formatted
  S
  kind('hashy') { pick(['nil', '[]', '[[1, 2]]', 'ToHash.new({a: 1})', 'ToHash.new(1)', '"a"', '1', 'Pt2.new(1, 2)', '{a: 1}', '{}', '[1]', 'Hsh[a: 1]']) }

  hand 'Integer', <<~'C'
    Integer("0b1010", 2)
    Integer("z", 36)
    Integer(nil)
    Integer("abc")
    Integer(nil, exception: false)
    Integer("abc", exception: false)
    Integer(Float::NAN)
    Integer(1e30)
    Integer("1" * 60)
    Integer("a\u00e9")
    Integer("1", 2, 3)
    Integer()
  C
  hand 'Float', <<~'C'
    Float("1.5")
    Float("abc")
    Float(nil)
    Float("")
    Float("1" * 400)
    Float("0." + "0" * 50 + "1")
    Float("9007199254740993")
    Float("0.1e-6")
  C
  hand 'String', <<~'C'
    String(nil)
    String(Plain.new).class
    String(BasicObject.new)
    r = "a"; String(r).equal?(r)
  C
  hand 'Array', <<~'C'
    Array(nil)
    Array({a: 1})
    Array(1..3)
    Array("a\nb")
    r = [1]; Array(r).equal?(r)
  C
  hand 'Rational', <<~'C'
    Rational("0.75")
    Rational(0.1)
    Rational(1, 0)
    Rational(1.5, 2)
    Rational("1/3", 2)
    Rational(nil)
    Rational(1i)
    Rational(1, nil)
    Rational(6, 4)
    Rational(6, -4)
  C
  hand 'Complex', <<~'C'
    Complex("1+2i")
    Complex(1, 2)
    Complex(1, nil)
    Complex("1", "2")
    Complex(1i, 1i)
    Complex(1, 2.0)
    Complex(ToC.new)
    Complex(nil)
  C
  hand 'format', <<~'C'
    format("%08.3f", 3.14159)
    format("%+x", -255)
    format("%#x %#o %#b", 255, 8, 5)
    format("%x", -255)
    format("%.10x", -1)
    format("%s and %p", "a", "a")
    format("%-10s|", "\u65e5\u672c")
    format("%c", "\u65e5")
    format("%e", 0)
    format("%g %g %g", 1e10, 1e-5, 123456789.0)
    format("%a", 1.0)
    format("%.0f %.0f", 0.5, 1.5)
    format("%f", Float::INFINITY)
    format("%05f", -Float::INFINITY)
    format("%d", 10**30)
    format("%d", 1.9e20)
    format("%<x>.2f %{y}", x: 1, y: 2)
    format("%<x>d", {})
    format("%1$s %2$s %1$s", "a", "b")
    format("%*d", 5, 1)
    format("%-*d|", 5, 1)
    format("%.3d", 5)
    format("% d", 5)
    format("%s")
    format(1)
    format()
    format("%f", 1/3r)
    format("%.20f", 1/3r)
    format("%.50f", 0.1)
    format("%s", nil).encoding
    format("%d", "0b11")
    format("%d", "1.5")
    format("%.2s", "abc")
    format("%010s|", "ab")
    format("%s", ToS.new("x"))
  C
  hand 'sprintf', <<~'C'
    sprintf("%d", 1)
    sprintf("%s", :a)
  C
end
