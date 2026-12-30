ClassSpec.define 'Struct' do
  many '.new', 'inspect'
  helper 'Point', 'Point = Struct.new(:x, :y)'
  helper 'Kw', 'Kw = Struct.new(:a, :b, keyword_init: true)'
  helper 'One', 'One = Struct.new(:v)'
  helper 'Five', 'Five = Struct.new(:a, :b, :c, :d, :e) { def sum; a + b; end; def to_s; "five"; end }'
  helper 'SubPoint', 'class SubPoint < Struct.new(:x, :y); def z; 9; end; end'
  helper 'Fixed', 'Fixed = Struct.new(:a, :b, keyword_init: false)'
  kind('mutation', 'r[0] = 5', 'r[-1] = "m"', 'r[0] = nil')
  kind('struct') do
    case rng.rand
    when 0..0.4 then "Point.new(#{k_elem}, #{k_elem})"
    when 0.4..0.65 then "Five.new(#{items(:elem, 5)})"
    when 0.65..0.75 then "Kw.new(a: #{k_elem}, b: #{k_elem})"
    else pick(['Point.new', 'Point.new(1)', 'One.new([1, [2, {a: 3}]])', 'One.new({a: [10, 20]})', 'One.new(Point.new(1, 2))', 'SubPoint.new(1, 2)', 'Kw.new(a: 1)', 'Kw.new', 'Fixed.new({a: 1})',
               'Point.new(x: 1, y: 2)', 'Struct.new(:q).new(1)', 'Point.new("a", "b")', 'Point.new(1.0, 2)', 'One.new(Float::NAN)', '(q = One.new(1); q.v = q; q)', '(q = Point.new(1, 2); q.y = [q]; q)']) end
  end
  recv { value('struct') }
  kind('other') { chance(0.8) ? value('struct') : k_any }
  kind('member') { chance(0.85) ? pick(%w[:x :y :a :b :v "x" "a" :x 0 1 -1 -2 0 1]) : pick(['2', '-3', '7', '1.9', 'nil', ':zork', '"zork"', 'ToInt.new(0)', '2**64', 'ToStr.new("x")', '[]']) }
  kind('at') { chance(0.75) ? pick(%w[0 1 -1 -2 0 1 (0..1) (0..) (-2..) (1...5)]) : pick(['5', '-9', '(7..9)', '(-9..2)', 'ToInt.new(1)', 'nil', '1.5', ':x', '2**64']) }
  kind('step') { pick(%w[0 1 :a "a" -1 :x :v 5 nil]) }
  kind('keys') { chance(0.8) ? pick(['nil', '[:x]', '[:x, :y]', '[:a, :zork, :b]', '[]', '[:x, :y, :a, :b]', '[:zork]', '["x"]', '[0]', '[:v]']) : k_any }
  kind('field') { chance(0.85) ? pick(%w[:a :b :c :d "e" :size :f? :g]) : pick(['"Lower"', '1', 'nil', ':a', '"Gate"', '"gate"', 'ToStr.new("q")', ':"a b"']) }
  kind('init') { pick(%w[true false nil 1]) }

  sigs <<~S
    .new: field* >.members | field field >.new(1,2) | field field >.new(1) | field field >.new(1,2,3) | field field field keyword_init:init >.new(a:1) | field* keyword_init:init >.inspect | =:a =:b keyword_init:init >.new({a:1})
    == eql?: other
    []: member
    []=: member elem
    deconstruct hash inspect to_s length size members to_a values:
    deconstruct_keys: keys
    dig: member | member step | member step step | member step*
    each: &test!
    each_pair: &pair!
    filter select: &test! | elem &test
    to_h: | &topair | &pair
    values_at: at* | at at
    initialize: elem* | elem elem
    initialize_copy: other
  S
  shape 'hash'

  # The methods of a class that Struct.new makes belong to no core class, so they are only tried here.
  hand '.new', <<~C
    Struct.new(:a, :b).new(1, 2)
    Struct.new(:a, :b).new(1, 2, 3)
    Struct.new(:a, :b)[1, 2]
    Struct.new(:a, :a)
    Struct.new
    Struct.new("Gate")
    Struct.new("Gate", :a).new(1)
    Struct.new("Gated", :a); Struct::Gated.new(4)
    Struct.new("lower", :a)
    Struct.new(:a, "b").members
    Struct.new(1)
    Struct.new(:a, 1)
    Struct.new(:a) { def twice; a * 2; end }.new(4).twice
    Struct.new(:a) { |c| y << c.members; def self.make; new(8); end }.make
    Struct.new(:a, keyword_init: true).new(1)
    Struct.new(:a, keyword_init: true).new(a: 1, zork: 2)
    Struct.new(:a, keyword_init: true).new({a: 1})
    Struct.new(:a, keyword_init: true).inspect
    Struct.new(:a, keyword_init: true).keyword_init?
    Struct.new(:a, keyword_init: false).keyword_init?
    Struct.new(:a).keyword_init?
    Struct.new(:a).new(a: 1)
    Struct.new(:a, keyword_init: false).new(a: 1)
    Struct.new(:a, zork: 1)
    Point.members
    Point.new(1, 2).x
    r = Point.new(1, 2); r.x = 5
    r = Point.new(1, 2).freeze; r.x = 5
    r = Point.new(1, 2); r.y += 3
    Point.new(1, 2).x(3)
    Point.instance_methods(false).sort
    Point.superclass
    Point.name == "Point"
    Point.ancestors.include?(Enumerable)
    SubPoint.new(1, 2).z
    SubPoint.new(1, 2).inspect
    SubPoint.members
    Class.new(Point).new(3, 4)
    Point.new(1, 2).dup.equal?(1)
    r = Point.new([1], 2); d = r.dup; d.x << 2; d.y = 7; d
    r = Point.new(1, 2).freeze; r.dup.frozen?
    r = Point.new(1, 2).freeze; r.clone.frozen?
    case Point.new(1, 2); in [a, b]; [a, b]; end
    case Point.new(1, 2); in {x:, y:}; [x, y]; end
    case Point.new(1, 2); in Point(x: Integer => q); q; end
    a, b = *Point.new(1, 2); [b, a]
    Point.new(3, 1).sort
    Point.new(3, 1).map { |x| x * 2 }
    Point.new(3, 1).sum
    Point.new(3, 1).include?(1)
    Point.new(3, 1).each_with_index.to_a
    Struct.new(:a, :b, :c, :d, :e, :f, :g, :h, :i, :j, :k, :l).new(*1..12)
    Struct.new(:a, :b, :c, :d, :e, :f, :g, :h, :i, :j, :k, :l).new(*1..12).l
    Point.allocate
    Struct.allocate
  C
  hand '==', <<~C
    Point.new(1, 2) == Point.new(1.0, 2)
    Point.new(1, 2).eql?(Point.new(1.0, 2))
    Point.new(1, 2) == SubPoint.new(1, 2)
    Point.new(1, 2) == [1, 2]
    r = Point.new(1); r.y = r; s = Point.new(1); s.y = s; r == s
  C
  hand 'hash', <<~C
    Point.new(1, 2).hash == Point.new(1, 2).hash
    Point.new(1, 2).hash == Point.new(1.0, 2).hash
    {Point.new(1, 2) => 3}[Point.new(1, 2)]
    r = Point.new(1); r.y = r; r.hash.class
  C
  hand 'inspect', <<~C
    r = Point.new(1, 2); r.x = r; r.inspect
    Struct.new(:a).new(1).inspect
    Struct.new(:a, :"b c", :D, :e?).new(1, 2, 3, 4).inspect
    Struct.new(:"@a").new(1).inspect
    Point.new(Point.new(1, 2), "s").inspect
    Five.new(1).to_s
  C
  hand 'to_h', <<~C
    Point.new(1, 2).to_h { |k, v| [k.to_s, v * 2] }
    Point.new(1, 2).to_h { |k, v| 5 }
    Point.new(1, 2).to_h { |k, v| [k] }
  C
  hand '[]', <<~C
    Point.new(1, 2)[2]
    Point.new(1, 2)[-3]
    Point.new(1, 2)[:zork]
    Point.new(1, 2)["zork"]
    Point.new(1, 2)[Object]
  C
  hand 'dig', <<~C
    One.new({a: [10, 20]}).dig(:v, :a, 1)
    One.new(5).dig(:v, 1)
    One.new([1]).dig(:zork)
    One.new([1]).dig
    Point.new(One.new(4), 1).dig(0, :v)
  C
end
