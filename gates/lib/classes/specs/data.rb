ClassSpec.define 'Data' do
  calls 100
  helper 'Coord', 'Coord = Data.define(:x, :y)'
  helper 'Empty', 'Empty = Data.define'
  helper 'Money', 'Money = Data.define(:amount, :unit) { def initialize(amount:, unit: "EUR"); super(amount: Float(amount), unit:); end; def to_s; "money"; end; def <=>(o); amount <=> o.amount; end; include Comparable }'
  helper 'Wrap', 'Wrap = Data.define(:v)'
  helper 'SubCoord', 'class SubCoord < Coord; def sum; x + y; end; end'
  helper 'Coord3', 'class Coord3 < Data.define(:x, :y, :z); end'
  kind('data') do
    case rng.rand
    when 0..0.35 then "Coord.new(#{k_elem}, #{k_elem})"
    when 0.35..0.5 then "Coord.new(x: #{k_elem}, y: #{k_elem})"
    when 0.5..0.65 then "Wrap.new(#{k_elem})"
    else pick(['Empty.new', 'Money.new(3)', 'Money.new(amount: "4.5", unit: "USD")', 'Coord3.new(1, 2, 3)', 'Wrap.new([1, 2])', 'Wrap.new(Coord.new(1, 2))', 'Coord.new(1.0, 2)', 'Wrap.new(Float::NAN)', 'Coord[1, 2]', 'Wrap.new({a: 1})', 'Wrap.new("s")', 'Wrap.new(nil)']) end
  end
  recv { value('data') }
  recv_for('initialize') { pick(['Coord.new(1, 2)', 'Wrap.new(1)', 'Coord.allocate', 'Wrap.allocate']) }
  recv_for('with') { chance(0.75) ? "Coord.new(#{k_elem}, #{k_elem})" : value('data') }
  kind('other') { chance(0.88) ? value('data') : k_any }
  kind('keys') { chance(0.85) ? pick(['nil', '[:x]', '[:x, :y]', '[:v]', '[:y, :zork, :x]', '[]', '["x"]', '[:x, :y, :v, :z]', '[0]']) : k_any }
  kind('field') { chance(0.88) ? pick(%w[:a :b :c :d "e" :f? :g]) : pick(['1', 'nil', ':a', ':a=', '"b="', 'ToStr.new("q")', ':"a b"', ':A']) }
  sigs <<~S
    .define: field* >.members | field field >.new(1,2) | field >.new(1) | field field >.new(1) | field field >.new(1,2,3) | field* >.instance_methods(false).sort | =:a =:b >.new(a:1,b:2) | =:a =:b >.new(a:1,zork:2)
    == eql?: other
    deconstruct hash inspect members to_h to_s:
    to_h: | &topair | &pair
    deconstruct_keys: keys
    with: | @3 x:elem | @3 x:elem y:elem | y:elem | v:elem | elem | amount:small | zork:elem
    initialize: x:elem y:elem | v:elem | elem elem | x:elem
    initialize_copy: other
  S
  # `Data.new` does not exist, only `new` of the classes it makes
  makes 'Coord'
  shape 'hash'

  hand '.define', <<~C
    Data.define(:a, :a)
    Data.define(:a=)
    Data.define("a").members
    Data.define(1)
    Data.define.new
    Data.define.new(1)
    Data.define(:a) { def twice; a * 2; end }.new(4).twice
    Data.define(:a).new(1)
    Data.define(:a).instance_methods(false).sort
    Data.define(:a, :b).inspect
    Coord.new(1)
    Coord.new(1, 2, 3)
    Coord.new(x: 1)
    Coord.new(x: 1, y: 2, z: 3)
    Coord.new(x: 1, z: 3)
    Coord.new("x" => 1, "y" => 2)
    Coord.new({x: 1, y: 2})
    Coord[1, 2]
    Coord[x: 1, y: 2]
    Coord.members
    Coord.name
    Coord.superclass
    Coord.new(1, 2).x
    Coord.new(1, 2).x(1)
    Coord.new(1, 2).frozen?
    Coord.new(1, 2).x = 3
    r = Coord.new([1], 2); r.x << 5; r
    Coord.new(1, 2).instance_variable_set(:@a, 1)
    SubCoord.new(1, 2).sum
    SubCoord.new(1, 2)
    Money.new(3)
    Money.new("x")
    Money.new(3) < Money.new(4)
    case Coord.new(1, 2); in {x:, y:}; [x, y]; end
    case Coord.new(1, 2); in Coord[a, b]; [a, b]; end
    case Coord.new(1, 2); in {x: String}; 1; else 2; end
    Data.new
    Data.allocate
    Data.define(:a).respond_to?(:define)
    Data.define(:a, zork: 1)
  C
  hand '==', <<~'C'
    Coord.new(1, 2) == Coord.new(1.0, 2)
    Coord.new(1, 2).eql?(Coord.new(1.0, 2))
    Coord.new(1, 2) == SubCoord.new(1, 2)
    Data.define(:x).new(1) == Data.define(:x).new(1)
  C
  hand 'hash', <<~'C'
    Coord.new(1, 2).hash == Coord.new(1, 2).hash
    Coord.new(1, 2).hash == Coord.new(2, 1).hash
    {Coord.new(1, 2) => 3}[Coord.new(1, 2)]
  C
  hand 'inspect', <<~'C'
    Data.define(:a).new(1).inspect
    Wrap.new(Wrap.new(1)).inspect
    r = Wrap.new([]); r.v << r; r.inspect
    Empty.new.inspect
    Money.new(1).inspect
    Money.new(1).to_s
  C
  hand 'with', <<~'C'
    Coord.new(1, 2).with(y: 5)
    r = Coord.new(1, 2); r.with.equal?(r)
    Coord.new(1, 2).with(zork: 1)
    Coord.new(1, 2).with(1)
    Coord.new(1, 2).with({y: 1})
    Money.new(1).with(amount: "7")
    Coord.new(1, 2).with("y" => 5)
  C
  hand 'to_h', <<~'C'
    Coord.new(1, 2).to_h { |k, v| [k.to_s, v] }
    Coord.new(1, 2).to_h { 1 }
  C
  hand 'initialize_copy', <<~'C'
    Coord.new(1, 2).dup
    Coord.new(1, 2).dup.frozen?
    Coord.new(1, 2).clone(freeze: false).frozen?
  C
end
