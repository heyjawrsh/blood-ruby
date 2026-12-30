ClassSpec.define 'Marshal' do
  calls 200
  helper 'Pt3', 'Pt3 = Struct.new(:x, :y)'
  helper 'Rec3', 'Rec3 = Data.define(:x)'
  helper 'Ivars', 'class Ivars; attr_accessor :a, :b; def initialize(a, b); @a = a; @b = b; end; def ==(o); Ivars === o && o.a == @a && o.b == @b; end; def inspect; "Ivars(#{@a.inspect}, #{@b.inspect})"; end; end'
  helper 'Dumper', 'class Dumper; def initialize(v); @v = v; end; def marshal_dump; [@v, 1]; end; def marshal_load(a); @v = a[0]; end; def inspect; "Dumper(#{@v.inspect})"; end; end'
  helper 'OldDumper', 'class OldDumper; def initialize(v); @v = v; end; def _dump(level); @v.to_s; end; def self._load(s); new(s + "!"); end; def inspect; "OldDumper(#{@v.inspect})"; end; end'
  helper 'BadDumper', 'class BadDumper; def _dump(level); 3; end; def inspect; "BadDumper"; end; end'
  helper 'MarshalHost', 'class MarshalHost; include Marshal; def inspect; "MarshalHost"; end; end'
  host 'MarshalHost.new'
  recv 'MarshalHost.new'
  helper 'Mod', 'module Mod; end'
  kind('plain') do
    pick(['nil', 'true', 'false', '0', '1', '-1', '122', '123', '-123', '-124', '255', '256', '65536', '-65537', '2**30 - 1', '2**30', '-2**30', '-2**30 - 1', '2**31', '2**62', '2**64', '-2**70', '1.5', '-0.0', '1e100', '0.1', 'Float::NAN', 'Float::INFINITY', '-Float::INFINITY',
          '1.0', '123456789.123', '"abc"', '""', '"\u00e9"', '"\xff".b', '"abc".dup.force_encoding("US-ASCII")', ':a', ':"\u00e9"', ':"a b"', '3r', '2i', '(1..3)', '(1...3)', '("a".."c")', '(1..)', '/ab+/i', '/\u00e9/', 'String', 'Comparable', 'Math', 'Pt3.new(1, "a")', 'Ivars.new(1, [2])', 'Dumper.new(3)',
          'OldDumper.new("q")', 'Ivars.new(:a, :a)', 'Str.new("x")', 'Ary[1, 2]', 'Hsh[a: 1]', 'Hash.new(5).merge!({a: 1})', 'Set[1, 2]', 'Rec3.new([1])', '{"a" => 1}.compare_by_identity', k_int, k_float, k_text, k_word])
  end
  kind('object') { chance(0.55) ? value('plain') : pick(["[#{Array.new(rng.rand(0..4)) { value('plain') }.join(', ')}]", "{#{Array.new(rng.rand(0..3)) { "#{k_elem} => #{value('plain')}" }.join(', ')}}", "[[#{value('plain')}], {a: #{value('plain')}}]", "Ivars.new(#{value('plain')}, #{value('plain')})", "Pt3.new(#{value('plain')}, nil)", '(s = "x"; [s, s, :k, :k])', '(a = [1]; a << a; a)', '(h = {}; h[:h] = h; h)']) }
  # what cannot be dumped
  kind('refused') { pick(['proc { 1 }', 'Hash.new { 1 }', 'BadDumper.new', 'Object.new.method(:to_s)', '/a/.match("a")', '[proc { 1 }]', 'Class.new', 'Class.new.new', '(o = Object.new; def o.x; 1; end; o)', '[1].each', '$stdout', 'Module.new', 'Struct.new(:a).new(1)']) }
  kind('depth') { pick(%w[0 1 2 3 -1 nil 10 "2"]) }
  # the bytes come from this interpreter, made for this seed
  kind('bytes') do
    data = begin
      Marshal.dump(pick([nil, 1, -300, 2**40, 1.25, 'text', "\u00e9", :sym, [1, [2, :a, :a]], { a: 1, 'b' => nil }, 1..4, 3r, 1i, /x/i, [String, Math], 'x'.b, [0.5, 0.5], Comparable, rng.rand(10**15), k_word, rng.rand(-1.0..1.0)]))
    end
    data = data.dup
    case rng.rand
    when 0..0.7 then nil
    when 0.7..0.8 then data = data.byteslice(0, rng.rand(0..data.bytesize - 1))
    when 0.8..0.86 then data.setbyte(rng.rand(0..1), pick([3, 4, 5, 9, 200]))
    else data = pick(["\x04\bo:\rNopeZork\x00", "\x04\bc\rNopeZork", "\x04\bq", "\x04\b;\x06", "\x04\b@\x07", "\x04\b[\x07i\x06", "\x04\bS:\bPt3\x07:\x06xi\x06:\x06zi\x07", "\x04\bu:\vString\x06x", "\x04\bi", "\x04\bc\vMath"]) end
    "#{data.b.dump}.b"
  end
  kind('src') { chance(0.9) ? value('bytes') : pick(['nil', '3', '""', 'ToStr.new("\x04\bi\x06".b)', '[]', ':a']) }
  kind('proc') { chance(0.8) ? pick(['->(x) { y << x; x }', 'proc { |x| y << x; x }', '->(x) { x.is_a?(Integer) ? x + 1 : x }', 'nil', 'proc { 7 }']) : pick(['3', ':to_s', '->() { 1 }']) }
  kind('round') { "Marshal.load(Marshal.dump(#{value('object')}))" }
  kind('frozen') { "Marshal.load(Marshal.dump(#{value('object')}), freeze: true)#{pick(['', '.frozen?'])}" }
  kind('traced') { "Marshal.load(Marshal.dump(#{value('object')}), #{value('proc')}#{pick(['', ', freeze: true'])})" }
  sigs <<~S
    .dump: @5 object | object depth | refused | object any
    .load: @2 src | src proc | src freeze:bool | @5 !round | !frozen | @2 !traced
    .restore: @2 src | src proc | !round
  S

  hand '.dump', <<~'C'
    Marshal.dump([1, 2.5, "a", :b, nil, true, {c: 3}])
    r = [1]; Marshal.dump([r, r])
    s = "a"; s.instance_variable_set(:@z, 1); Marshal.dump(s)
    o = Object.new; o.extend(Mod); Marshal.dump(o)
    Marshal.dump([[[1]]], 2)
    Marshal.dump([[[1]]], 9)
    Marshal.dump(proc { })
    Marshal.dump(Class.new)
    Marshal.dump(1, 2, 3)
    Marshal.dump
    Marshal.dump(Object.new).size
    Marshal.dump(ArgumentError.new("x"))
    Marshal.dump(Pt3.new(1, 2))
    Marshal.dump(Process)
    Marshal.dump("a").encoding
    Marshal.dump([1.0, 1.0])
  C
  across '.dump', <<~'C'
    Marshal.dump("a".dup.force_encoding("Shift_JIS"))
    Marshal.dump(Time.at(0, 5, :nsec).utc)
    Marshal.dump(Encoding::UTF_8)
    Marshal.dump(Random.new(3)).size
  C
  hand '.load', <<~'C'
    Marshal.load(Marshal.dump(ArgumentError.new("x")))
    s = Marshal.load(Marshal.dump([q = "a", q])); s[0].equal?(s[1])
    o = Object.new; o.extend(Mod); Mod === Marshal.load(Marshal.dump(o))
    Marshal.load("\x04\x09i\x06".b)
    Marshal.load("\x03\x08i\x06".b)
    Marshal.load("")
    Marshal.load("\x04\bi".b)
    s = "a"; s.instance_variable_set(:@z, 1); Marshal.load(Marshal.dump(s)).instance_variable_get(:@z)
    Marshal.load(Marshal.dump("a" * 300)).size
    Marshal.load(Marshal.dump((1..300).to_a)).sum
    r = [1]; r << r; q = Marshal.load(Marshal.dump(r)); q[1].equal?(q)
    Marshal.load(Marshal.dump(Hash.new(5)))[:zork]
    Marshal.load(Marshal.dump({a: 1}.compare_by_identity)).compare_by_identity?
    Marshal.load(Marshal.dump(["a", String]), freeze: true).map(&:frozen?)
    Marshal.load(Marshal.dump([1, "a", :b]), ->(x) { y << x; x })
  C
  across '.load', <<~'C'
    Marshal.load(Marshal.dump(Time.at(0, 5, :nsec).utc)).nsec
    r = Random.new(3); r.rand; s = Marshal.load(Marshal.dump(r)); r.rand == s.rand
  C
  hand 'dump', <<~'C'
    Class.new { include Marshal; def go; dump(1); end }.new.go
  C
end
