ClassSpec.define 'Hash' do
  many 'inspect', '[]=', 'merge'
  helper 'Key', 'class Key; attr_reader :n; def initialize(n); @n = n; end; def hash; 1; end; def eql?(o); Key === o && o.n == @n; end; def inspect; "Key(#{@n})"; end; end'
  helper 'Dflt', 'class Dflt < Hash; def default(k = nil); [k]; end; end'
  kind('mutation', 'r[:zz] = 1', 'r.delete(:a)', 'r.clear', 'r[:a] = 9', 'r.default = 3')
  kind('key') { chance(0.8) ? pick(%w[:a :b :c :d :a :b 1 2 "a" "b" nil 1.0 [1]]) : pick(['0', '2**64', '-0.0', 'Key.new(1)', '[1, 2]', 'Object', '"zork"', 'Float::NAN', '{a: 1}', 'Plain.new', 'true']) }
  kind('hash') do
    case rng.rand
    when 0..0.42 then k_hash
    when 0.42..0.65 then "{#{Array.new(rng.rand(0..5)) { "#{value('key')} => #{k_elem}" }.uniq { it[/\A.*? =>/] }.join(', ')}}"
    else pick(['{}', '{a: 1}', '{a: 1, b: 2, c: 3}', '{"a" => 1, :a => 2}', '{a: {b: {c: 1}}}', '{a: [1, [2]], b: nil}', '{1 => :x, 1.0 => :y}', 'Hash.new(5)', 'Hash.new { |h, k| h[k] = k.to_s }', 'Hash.new { |h, k| k }.merge!({a: 1})',
               'Hash.new(7).merge!({a: 1})', '{"a" => 1}.compare_by_identity', '{a: 1, b: 2}.compare_by_identity', 'Hsh[a: 1, b: 2]', '{Key.new(1) => :x, Key.new(2) => :y}', '{b: 1, a: 1, c: 1}', '{nil => nil}',
               '(q = {a: 1}; q[:self] = q; q)', '{a: 1, b: 2, c: 3, d: 4, e: 5, f: 6, g: 7, h: 8, i: 9, j: 10}', '{"k" => "v", "x y" => "z"}', '{"a b": 1, if: 2, A: 3, a?: 4, "=": 5}']) end
  end
  recv { value('hash') }
  kind('other') { chance(0.88) ? value('hash') : pick(['ToHash.new({a: 1})', 'nil', '[[1, 2]]', '3', 'ToHash.new(1)', '[]', '"a"']) }
  kind('val') { chance(0.9) ? k_elem : pick(%w[7 9 "v" nil]) }
  kind('proc') { chance(0.75) ? pick(['proc { |h, k| k }', '->(h, k) { [k] }', 'nil', 'proc { 5 }']) : pick(['->(a) { a }', '3', 'ToProc.new(1)', ':to_s', '->() { 1 }', '->(a, b, c) { 1 }']) }
  kind('pattern') { pick(['[:a, 1]', 'Array', 'nil', '->(x) { x[1] == 2 }', 'Integer']) }
  kind('renames') { chance(0.88) ? pick(['{a: :b}', '{a: :z, b: :a}', '{}', '{zork: 1}', '{a: nil}', '{a: 1, b: 1}']) : k_any }
  kind('level') { chance(0.85) ? pick(%w[0 1 2 -1 3]) : pick(%w[nil "1" 2**64 ToInt.new(1)]) }
  kind('capacity') { chance(0.8) ? pick(%w[0 10 1]) : pick(%w[-1 nil "3"]) }

  sigs <<~S
    .[]: | other | key val | key val key val | key val key | pairs | hash
    .new: | val | &pair | val capacity:capacity | capacity:capacity | val &pair
    .ruby2_keywords_hash .ruby2_keywords_hash?: other
    .try_convert: other | any
    < <= > >= == eql?: other
    []: key
    []= store: key val
    any?: | &pair | pattern
    assoc: key
    rassoc key has_value? value?: val
    clear compact compact! compare_by_identity compare_by_identity? default_proc empty? freeze hash inspect invert keys length rehash size shift to_a to_hash to_s values:
    to_proc: | >.call(:a) | >.call(1,2) | >.lambda? | >.arity
    deconstruct_keys: any
    default: | key
    default=: val
    default_proc=: proc
    delete: key | key &none
    delete_if reject reject! select select! filter filter! keep_if: &pair! | &test!
    dig: key | key key | key idx
    each each_pair: &pair! | &map!
    each_key each_value: &map!
    except slice values_at: key*
    fetch: key | key | key val | key &none
    fetch_values: key* | key key &none
    flatten: | level
    has_key? include? key? member?: key
    merge merge! update: other | other other | | other &conflict
    replace initialize_copy: other
    to_h: | &topair | &pair
    transform_keys transform_keys!: &map! | renames | renames &map
    transform_values transform_values!: &map!
    initialize: | val | &pair | val capacity:capacity | capacity:capacity | val &pair
  S
  kind('pairs') { pick(['[[1, 2], [3, 4]]', '[[1, 2], [3]]', '[[1, 2, 3]]', '[1, 2]', '[]', '[[:a, 1]]', 'ToAry.new([[1, 2]])']) }
  kind('idx') { pick(%w[0 1 -1 :b :c "k"]) }
  shape 'hash'

  hand 'hash', <<~'C'
    {a: 1, b: 2}.hash == {b: 2, a: 1}.hash
    {a: 1}.hash == {a: 2}.hash
    {{a: 1} => 2}[{a: 1}]
    {}.hash == {}.hash
    r = {}; r[:a] = r; r.hash.class
  C
  hand 'inspect', <<~C
    r = {}; r[:a] = r; r.inspect
    {"a" => 1, :b => 2, 1 => 3, nil => 4}.inspect
    {"a b": 1, "a": 2, :+ => 3, :a? => 4, :a! => 5, :a= => 6, :[] => 7, :@a => 8, :$a => 9, :A => 10}.inspect
    {"\\u00e9": 1, "\\u00e9" => 2}.inspect
    {if: 1, nil: 2, self: 3}.inspect
    {1.0 => {a: [1, {}]}}.inspect
  C
  hand 'default', <<~'C'
    Hash.new { |h, k| [h.size, k] }.default(4)
    Hash.new { |h, k| 1 }.default
    Hash.new(5).default(1)
    r = Hash.new([]); r[:a] << 1; r[:b]
  C
  hand 'default=', <<~'C'
    r = Hash.new { 1 }; r.default = 2; [r.default_proc, r[:x]]
  C
  hand 'default_proc=', <<~'C'
    r = Hash.new(1); r.default_proc = proc { 2 }; [r.default, r[:x]]
    r = {}; r.default_proc = nil; r.default_proc
  C
  hand '[]', <<~'C'
    Dflt.new[:a]
    {[1] => 2}[[1]]
    {1 => 2}[1.0]
    {0.0 => 1}[-0.0]
    {Float::NAN => 1}[Float::NAN]
    r = {[1] => 2}; r.keys[0] << 2; r[[1, 2]]
  C
  hand 'rehash', <<~'C'
    r = {[1] => 2}; r.keys[0] << 2; r.rehash; r[[1, 2]]
    r = {a: 1, b: 2}; r.each { r.rehash }
  C
  hand '[]=', <<~'C'
    r = {}; s = "a"; r[s] = 1; [r.keys[0].frozen?, r.keys[0].equal?(s), s.frozen?]
    r = {a: 1}; r.each { |k, v| r[:new] = 1 }
    r = {a: 1}; r.each { |k, v| r[:a] = 2 }; r
    r = {b: 1, a: 2}; r[:b] = 3; r.to_a
    r = {}.compare_by_identity; s = "a"; r[s] = 1; [r[s], r["a".dup], r.keys[0].frozen?]
  C
  hand 'delete', <<~'C'
    r = {a: 1, b: 2, c: 3}; r.each { |k, v| r.delete(k); y << k }; r
    r = {a: 1, b: 2}; r.delete(:a); r[:a] = 3; r.to_a
    {a: 1}.delete(:zork) { |k| [k] }
  C
  hand 'compare_by_identity', <<~'C'
    r = {"a" => 1}; r.compare_by_identity; r["a"]
    r = {"a" => 1}; r.each { r.compare_by_identity }
    {}.compare_by_identity == {}
    {"a" => 1}.compare_by_identity.inspect
    {1 => 2, :a => 3}.compare_by_identity[1]
  C
  hand 'merge', <<~'C'
    {a: 1, b: 2}.merge({b: 3, c: 4}) { |k, o, n| y << [k, o, n]; o + n }
    Hash.new(5).merge({a: 1})[:zork]
    {a: 1}.merge({b: 2}, {c: 3})
    {a: 1}.merge
    Hsh[a: 1].merge({b: 1}).class
  C
  hand 'fetch', <<~'C'
    {a: 1}.fetch(:zork)
    {a: 1}.fetch("a")
    begin; {a: 1}.fetch(:z); rescue KeyError => e; [e.key, e.receiver]; end
    {}.fetch(:a, 1) { 2 }
  C
  hand 'each', <<~'C'
    {a: 1}.each { |x| y << x }
    {a: 1}.each { |k, v| y << [k, v] }
    {a: 1}.each(&->(k, v) { y << k })
    {a: 1}.each(&->(k) { y << k })
    {a: 1}.map { |k, v| [v, k] }
    {a: 1}.each_with_index.to_a
  C
  across 'each', <<~'C'
    {a: 1, b: 2}.each_pair.next
  C
  hand 'to_h', <<~'C'
    Hash.new(5).to_h.default
    Hsh[a: 1].to_h.class
    {a: 1}.to_h { |k, v| [v, k] }
    {a: 1}.to_h { 1 }
    {a: 1}.to_h { [1] }
    {"a" => 1}.compare_by_identity.to_h.compare_by_identity?
  C
  hand 'transform_keys', <<~'C'
    {a: 1, b: 2}.transform_keys({a: :c}, &:to_s)
    {a: 1, b: 2}.transform_keys(&:to_s)
    {a: 1, b: 2}.transform_keys { 1 }
  C
  hand 'transform_keys!', <<~'C'
    r = {a: 1, b: 2, c: 3}; r.transform_keys!({a: :b, b: :c, c: :a}); r
    r = {1 => :a, 2 => :b}; r.transform_keys!(&:succ); r
  C
  hand '==', <<~'C'
    {a: 1} == {a: 1.0}
    {a: 1}.eql?({a: 1.0})
    {a: 1, b: 2} == {b: 2, a: 1}
    {a: 1} == ToHash.new({a: 1})
    r = {}; r[:a] = r; r == r
    Hash.new(1) == Hash.new(2)
  C
  hand 'initialize', <<~'C'
    Hash.new(1) { 2 }
    Hash.new(1, 2)
    Hash.new(capacity: 5)
    Hash.new({a: 1}).default
    Hash.new(a: 1)
    Hash.new(3, capacity: 9)[:x]
    Hash.new(&->(a) { 1 })
    Hash.new(&->(a, b) { b })[4]
  C
  hand 'shift', <<~'C'
    {a: 1, b: 2}.shift
    Hash.new(5).shift
    {}.shift
  C
  hand 'to_proc', <<~'C'
    [:a, :b].map(&{a: 1})
    {a: 1}.to_proc.lambda?
    Hash.new { |h, k| k }.to_proc.call(3)
  C
  hand 'freeze', <<~'C'
    r = {a: 1}.freeze; r[:b] = 1
    r = {a: 1}.freeze; r.delete(:zork)
    r = Hash.new { |h, k| h[k] = 1 }.freeze; r[:a]
    r = {}.freeze; r.dup.frozen?
  C
end
