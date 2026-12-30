ClassSpec.define 'Array' do
  many '[]', '[]=', 'pack', 'flatten', 'sort', 'fill', 'inspect'
  kind('mutation', 'r << 99', 'r.pop', 'r.clear', 'r.shift', 'r[0] = 7', 'r.unshift(0)')
  kind('array') do
    case rng.rand
    when 0..0.5 then k_ints
    when 0.5..0.62 then k_words
    when 0.62..0.78 then k_mixed
    else pick(['[]', '[1]', '[3, 1, 2]', '[[1, 2], [3, 4]]', '[[1, [2, [3, [4]]]], 5]', '[["a", 1], ["b", 2]]', '[nil, false, nil]', '[1, 1.0, 1r]', '["a", "B", "c"]', '[0.1, 0.2, 0.3]', '[Float::NAN, 1.0]',
               'Ary[1, 2, 3]', '[2**64, 1, -2**64]', '[:a, :b]', '[[1, 2, 3], [4, 5, 6]]', '[1, 2, 2, 3, 3, 3]', '[{a: 1}, {b: 2}]', '[Cmp.new(2), Cmp.new(1)]', '(q = [1]; q << q; q)', '[1, "a", :b, 2.5, nil]', '(1..11).to_a']) end
  end
  recv { value('array') }
  recv_for('transpose') { pick(['[[1, 2], [3, 4]]', '[[1, 2, 3], [4, 5, 6]]', '[]', '[[]]', '[[1], [2, 3]]', '[1, 2]', '[[1, nil]]', '[ToAry.new([1, 2]), [3, 4]]', '[[], []]', "[[#{k_elem}, #{k_elem}], [#{k_elem}, #{k_elem}]]", '[[1, 2], 3]', "[#{k_ints}, #{k_ints}]"]) }
  recv_for('bsearch bsearch_index') { "[#{Array.new(rng.rand(0..8)) { rng.rand(-3..20) }.sort.join(', ')}]" }
  recv_for('assoc rassoc') { pick(['[["a", 1], ["b", 2]]', '[[1, 2], [3, 4], 5]', '[[:a, nil], [:b]]', '[[1.0, "x"], [1, "y"]]', '[]', '[ToAry.new([1, 9]), [1, 2]]', "[[#{k_elem}, #{k_elem}], [#{k_elem}, #{k_elem}]]"]) }
  recv_for('to_h') { pick(['[[1, 2], [3, 4]]', '[["a", 1], ["a", 2]]', '[]', '[[1, 2], 3]', '[[1, 2, 3]]', '[ToAry.new([1, 2])]', "[[#{k_elem}, #{k_elem}], [#{k_elem}, #{k_elem}]]", k_ints]) }
  recv_for('sum') { chance(0.75) ? pick([k_ints, '[0.1, 0.2, 0.3]', '[0.1] * 10', '[1, 2.5, 3r]', '[1e100, 1.0, -1e100]', '[3, 0.1, 2**64]', '["a", "b"]', '[[1], [2]]', '[1i, 2]', '[Float::INFINITY, 1.0]', '[Float::INFINITY, -Float::INFINITY]', '[1/2r, 1/3r]', '[2**62, 2**62]', '[nil]', "[#{k_float}, #{k_float}, #{k_int}]"]) : value('array') }
  kind('idx') { chance(0.85) ? rng.rand(-7..7).to_s : pick(%w[1.9 ToInt.new(1) nil 2**64 "1" -2**64 2**62 :a -0.5]) }
  kind('near') { rng.rand(-1..2).to_s }
  # a place to write to: far beyond the end would only make a huge array
  kind('place') { chance(0.88) ? rng.rand(-5..8).to_s : pick(%w[1.9 ToInt.new(1) nil 2**64 "1" -2**64 2**62 :a -99]) }
  kind('len') { chance(0.88) ? rng.rand(-1..6).to_s : pick(%w[ToInt.new(2) 2**62 1.5 nil "1" 2**64]) }
  kind('span') { a, b = rng.rand(-6..6), rng.rand(-6..7); chance(0.9) ? pick(["(#{a}..#{b})", "(#{a}...#{b})", "(#{a}..)", "(..#{b})", "((#{a}..#{b}) % 2)", "((#{a}..#{b}) % 3)", "(#{b}..#{a}).step(-2)", '((..-1) % 2)', '((-1..) % -1)']) : pick(['(1.5..3)', '("a".."b")', '(nil..nil)', '(0..2**64)', '(ToInt.new(0)..ToInt.new(1))', '(-99..1)', '(99..)', '((-99..) % 2)', '((1..3) % -1)']) }
  kind('writespan') { a, b = rng.rand(-4..6), rng.rand(-4..7); chance(0.9) ? pick(["(#{a}..#{b})", "(#{a}...#{b})", "(#{a}..)", "(..#{b})"]) : pick(['(1.5..3)', '("a".."b")', '(-99..1)', '((1..3) % 2)']) }
  kind('count') { chance(0.88) ? rng.rand(0..5).to_s : pick(%w[-1 nil 1.9 ToInt.new(2) 2**64 "2" 2**62]) }
  kind('few') { chance(0.88) ? rng.rand(-1..3).to_s : pick(%w[nil 1.9 ToInt.new(2) 2**64 "2" -2**64]) }
  kind('rounds') { chance(0.9) ? rng.rand(-1..3).to_s : pick(%w[1.9 ToInt.new(2) "2" :a]) }
  kind('times') { chance(0.85) ? rng.rand(0..3).to_s : pick(['-1', 'nil', '1.9', 'ToInt.new(2)', '2**64', '2**62', '", "', '"-"', 'ToStr.new("+")', ':a']) }
  kind('tuple') { chance(0.7) ? pick([rng.rand(0..6).to_s, k_elem]) : k_elem }
  kind('fill') { chance(0.9) ? k_elem : '"f"' }
  kind('level') { chance(0.85) ? pick(%w[0 1 2 -1 nil 3]) : pick(%w["1" 2**64 ToInt.new(1) 1.9 :a]) }
  kind('sep') { chance(0.75) ? pick(['", "', '"-"', '""', 'nil', '"\u00e9"']) : pick(['ToStr.new("+")', '1', ':a', '"\xff"', '[]']) }
  kind('random') { chance(0.85) ? "Random.new(#{rng.rand(1..99)})" : pick(['nil', '3', 'Object.new']) }
  kind('init') { chance(0.8) ? pick(%w[0 0.0 1 10 0r]) : pick(['"x"', '[]', 'nil', '1i', '2**64', '1e100']) }
  # pattern for all?, grep and the like
  kind('pattern') { chance(0.9) ? pick(['Integer', 'String', '(1..2)', '1', 'nil', '/a/', 'Numeric', 'Same.new(2)', '->(x) { x.to_s.size == 1 }', '"a"']) : k_any }
  kind('ifnone') { pick(['nil', '->() { :none }', 'proc { 0 }', '3']) }
  # values and the directives that take them
  kind('packed') do
    parts = Array.new(rng.rand(1..3)) do
      dir, vals = pick([['C', :i], ['c', :i], ['S', :i], ['s', :i], ['S>', :i], ['s<', :i], ['L', :i], ['l>', :i], ['L<', :i], ['Q', :i], ['q>', :i], ['n', :i], ['N', :i], ['v', :i], ['V', :i], ['U', :u], ['w', :w], ['a', :s], ['A', :s], ['Z', :s],
                        ['B', :b], ['b', :b], ['H', :h], ['h', :h], ['m', :s], ['m0', :s], ['M', :s], ['u', :s], ['x', nil], ['X', nil], ['@', nil], ['D', :f], ['d', :f], ['F', :f], ['f', :f], ['E', :f], ['e', :f], ['G', :f], ['g', :f], ['j', :i], ['I', :i], ['i!', :i], ['l_', :i], ['J', :i]])
      list = { i: ['0', '1', '-1', '255', '256', '65535', '70000', '2**31', '2**32 + 5', '-2**31', '2**63', '3.7'], u: %w[65 233 26085 128512 0], w: %w[0 1 127 128 300 2**40], s: ['"abc"', '""', '"a"', '"hello world"', '"\u00e9"', '"\xff\0"'],
               b: ['"1010"', '"1"', '"111100001"', '""'], h: ['"a1"', '"f"', '"0F2"', '""'], f: %w[0.0 1.5 -2.25 3 Float::INFINITY Float::NAN 1e40 -0.0] }[vals]
      n = %i[i f u w].include?(vals) ? pick([nil, nil, 1, 2, '*']) : pick([nil, 1, 2, 3, 5, '*'])
      n = pick([nil, 1, 2]) if vals.nil?
      n = nil if dir == 'm0'
      amount = !%i[i f u w].include?(vals) ? (vals ? 1 : 0) : n == '*' ? rng.rand(0..3) : (n || 1)
      ["#{dir}#{n}", Array.new(amount) { pick(list) }]
    end
    parts = [parts, ["#{pick(['C', 'y', '%', 'a', 'C2', 'U', 'w', 'C#x', ' C ', 'a!', '@-1'])}", [pick(['nil', '"x"', '-1', ':a', '2**70', '1.5'])]]].then { |all, bad| chance(0.12) ? all + [bad] : all }
    "[#{parts.flat_map(&:last).join(', ')}].pack(\"#{parts.map(&:first).join(pick(['', ' ']))}\"#{pick(['', '', '', '', ', buffer: +"zz"', ', buffer: "a".b', ', buffer: 3'])})"
  end

  sigs <<~S
    .[]: elem*
    .new: | @2 count | @3 count elem | count &map | ary
    .try_convert: ary | any
    & | - + concat union intersection difference intersect? replace initialize_copy: ary
    concat union intersection difference: ary* | ary ary
    * : times
    << : elem
    <=> == eql?: ary | array
    [] slice: idx | @2 idx len | @2 span
    []=: @2 place elem | @2 place len elem | place len ary | writespan ary | writespan elem
    all? any? none? one?: &test | | pattern
    append push prepend unshift: elem*
    assoc rassoc: tuple
    at delete_at: idx
    bsearch bsearch_index: &bs!
    clear compact compact! deconstruct empty? freeze hash inspect length minmax reverse reverse! size to_a to_ary to_s transpose:
    collect map collect! map!: &map!
    combination permutation: few &map! | few >.to_a
    permutation: | few &map! | few >.to_a | >.first(4)
    repeated_combination repeated_permutation: few &map! | few >.to_a
    count find_index index rindex: | elem | elem | &test
    cycle: &until | rounds &map! | rounds >.first(9) | >.first(4) | few >.size
    delete: elem | elem &none
    delete_if reject reject! keep_if select select! filter filter! partition: &test!
    detect find rfind: &test! | ifnone &test
    dig: idx | idx idx | idx idx idx
    drop take: count
    drop_while take_while: &test!
    each each_index reverse_each: &map!
    fetch: idx | idx | idx elem | idx &none
    fetch_values: near* | near | near near | idx idx &none
    fill: fill | fill place | fill place len | fill writespan | &map | place &map | place len &map | writespan &map
    first last pop shift: | count
    flatten flatten!: | level
    include?: elem
    insert: place elem* | place elem
    join: | sep | sep
    max min: | count | &cmp | count &cmp
    minmax: | &cmp
    product: ary | ary ary | | ary &map
    rotate rotate!: | idx
    sample: random:random | count random:random
    shuffle shuffle!: random:random
    slice!: idx | @2 idx len | @2 span
    sort sort!: | &cmp
    sort_by!: &sortkey!
    sum: | init | &key | init &key
    to_h: | &topair
    uniq uniq!: | &key
    values_at: idx* | near near | span | near span
    zip: ary | ary ary | enum | ary &map
    pack: !packed
    initialize: | @2 count | @3 count elem | count &map | ary
  S
  shape 'hash'
  keep_count 'cycle'

  hand 'hash', <<~'C'
    [1, 2].hash == [1, 2].hash
    [1, 2].hash == [2, 1].hash
    [1].hash == [1.0].hash
    {[1, [2]] => 3}[[1, [2]]]
    r = [1]; r << r; r.hash.class
    [].hash == [].hash
  C
  hand 'inspect', <<~'C'
    r = [1]; r << r; r.inspect
    [1, [2, nil], "a\n", :b, 1.0, {a: 1}].inspect
    ["\u00e9"].inspect.encoding
  C
  hand 'to_s', <<~'C'
    [Plain.new].to_s
  C
  hand 'join', <<~'C'
    r = [1]; r << r; r.join
    [1, [2, [3]]].join(",")
    [ToStr.new("a"), ToAry.new([1, 2])].join("-")
    [1, nil, :a].join("\u00e9").encoding
    [].join.encoding
    ["a".b, "\u00e9"].join
    ["\xff".b, "\u00e9"].join
  C
  hand '==', <<~'C'
    r = [1]; r << r; r == r
    [1] == ToAry.new([1])
    [1, 2] == [1.0, 2r]
    [Float::NAN] == [Float::NAN]
    r = [Float::NAN]; r == r
  C
  hand '<=>', <<~'C'
    [1, 2] <=> [1, 3]
    [1] <=> [1, 2]
    [1, "a"] <=> [1, 2]
    [] <=> []
    r = [1]; r << r; r <=> r
  C
  hand 'flatten', <<~'C'
    r = [1]; r << r; r.flatten
    [1, [2, [3, [4]]]].flatten(1)
    [ToAry.new([1, [2]])].flatten
    Ary[[1], 2].flatten.class
  C
  hand 'sort', <<~C
    [2, 1, 3].sort { |a, b| nil }
    [2, 1, 3].sort { |a, b| "x" }
    ["b", "B", "a"].sort
    [0.5, 1, 3r, -2**70].sort
    [[2, 1], [1, 2]].sort
    [5, 3, 9, 1, 7, 2, 8, 4, 6, 0].sort { |a, b| b <=> a }
  C
  across 'sort', <<~C
    [3, "a"].sort
    [3, nil].sort
    [Float::NAN, 1.0].sort
  C
  hand 'sort_by!', <<~'C'
    r = [3, 1, 2]; r.sort_by! { |x| -x }; r
  C
  across 'sort_by!', <<~'C'
    [1, "a"].sort_by! { |x| x }
  C
  hand 'max', <<~'C'
    [].max
    [3, 1, 2].max(2)
    [3, 1, 2].max(-1)
    ["a", "b"].max { |a, b| b <=> a }
  C
  across 'max', <<~'C'
    [1, "a"].max
    [1, 1.0].max
  C
  hand 'pack', <<~C
    [1, 2].pack("C*").encoding
    ["abc"].pack("a5")
    ["\\u00e9"].pack("U")
    [233].pack("U").encoding
    [65, 66].pack("CU").encoding
    ["a" * 60].pack("m")
    ["a" * 60].pack("u")
    ["a=b \\u00e9\\n"].pack("M")
    [1].pack("CC")
    [1].pack("y")
    [1, 2, 3].pack("C2")
    [1].pack(nil)
    [1].pack("C", buffer: "ab")
    [1].pack("@3C", buffer: +"ab")
  C
  across 'pack', <<~C
    ["a"].pack("p").size
  C
  hand 'product', <<~'C'
    [1, 2].product([3, 4], [5])
    [1, 2].product
    [1, 2].product([])
    ([0] * 1000).product([0] * 1000, [0] * 1000, [0] * 1000, [0] * 1000, [0] * 1000, [0] * 1000)
  C
  hand '*', <<~'C'
    [1, 2] * 3
    [1, 2] * ","
    Ary[1] * 2
    [1] * 2**62
    [] * 2**62
  C
  hand 'initialize', <<~'C'
    Array.new(3) { |i| i * i }
    Array.new(2**62)
    Array.new(-1)
    Array.new(3, 1) { |i| i }
    r = [1, 2]; r.send(:initialize); r
    Array.new(2) { break 5 }
    Ary.new(2, 0).class
  C
  hand '[]', <<~'C'
    Ary[1, 2, 3][0, 2].class
    [1, 2, 3, 4, 5][(0..) % 2]
    [1, 2, 3, 4, 5][(-1..0) % -2]
    [1, 2, 3][3, 1]
    [1, 2, 3][4, 1]
    [1, 2, 3][(9..) % 2]
    [1, 2, 3]["a"]
  C
  hand '[]=', <<~'C'
    r = [1, 2, 3]; r[0, 2] = 9; r
    r = [1, 2, 3]; r[0..1] = [7, 8, 9]; r
    r = [1]; r[4] = 5; r
    r = [1, 2, 3]; r[1..] = []; r
    r = [1]; r[-2] = 1
    r = [1]; r[-3..1] = 1
    r = [1]; r[0, -1] = 1
    r = [1, 2]; r[0, 1] = ToAry.new([5, 6]); r
  C
  hand 'each', <<~'C'
    r = [1, 2, 3]; r.each { |x| y << x; r.delete(x) }
    r = [1, 2]; r.each { |x| r << 5 if r.size < 5; y << x }
    [[1, 2], [3, 4]].each { |a, b| y << b }
    [[1, [2, 3]]].each { |a, (b, c)| y << c }
  C
  hand 'sum', <<~'C'
    [0.1, 0.2, 0.3].sum
    [0.1] .sum(0.2)
    [3, 5r].sum
    ["a", "b"].sum("")
    ["a"].sum
    [[1], [2]].sum([])
    [1e100, 1.0, -1e100].sum
    [0.1, 0.2, 0.3, 1i].sum
  C
  hand 'dig', <<~'C'
    [[1, [2, 3]]].dig(0, 1, 1)
    [1].dig(0, 1)
    [{a: [5]}].dig(0, :a, 0)
    [1].dig
  C
  hand 'cycle', <<~'C'
    [1, 2].cycle(2).size
    [1, 2].cycle.size
    [].cycle { |x| y << x }
    [].cycle.size
    [1, 2].cycle(nil).size
  C
  hand 'bsearch', <<~'C'
    [1, 4, 7].bsearch { |x| x >= 4 }
    [1, 4, 7].bsearch { |x| 4 <=> x }
    [1, 4].bsearch { "a" }
    [1, 4].bsearch { nil }
    [1, 4, 7].bsearch { |x| 0.1 }
    [1, 4, 7].bsearch { true }
  C
  hand 'fetch', <<~'C'
    [1].fetch(5)
    [1].fetch(-5)
    [1].fetch(5) { |i| i * 2 }
    [].fetch(0)
    [1].fetch(5, 1) { 2 }
  C
  hand 'shuffle', <<~'C'
    [1, 2, 3, 4, 5].shuffle(random: Random.new(42))
    [1, 2, 3].shuffle.sort
    [1, 2, 3].shuffle(random: Random).sort
    [1, 2, 3].shuffle(random: Class.new { def rand(n); 0; end }.new)
    [1, 2, 3].shuffle(random: Class.new { def rand(n); 99; end }.new)
    [1, 2, 3].shuffle(1)
  C
  hand 'shuffle!', <<~'C'
    r = [1, 2, 3, 4, 5]; r.shuffle!(random: Random.new(1)); r
    r = [1, 2].freeze; r.shuffle!
  C
  hand 'sample', <<~'C'
    [1, 2, 3, 4, 5].sample(random: Random.new(42))
    [1, 2, 3, 4, 5].sample(3, random: Random.new(42))
    (1..40).to_a.sample(12, random: Random.new(5))
    (1..900).to_a.sample(20, random: Random.new(5))
    [].sample
    [].sample(2)
    [1].sample
    [1, 2].sample(-1)
    [1, 2, 3].sample(9).sort
  C
  hand 'freeze', <<~'C'
    r = [1].freeze; r << 2
    r = [[1]].freeze; r[0] << 2; r
    r = [1]; r.freeze.equal?(r)
  C
  hand 'zip', <<~'C'
    [1, 2].zip(1..)
    [1, 2, 3].zip([4], [5, 6])
    [1, 2].zip([3, 4]) { |a, b| y << [a, b] }
    [1].zip(5)
  C
  hand 'uniq', <<~'C'
    [1, 1.0, 1r].uniq
    ["a", "a"].uniq
    [[1, 2], [1, 3]].uniq { |a, b| a }
    [0.0, -0.0].uniq
    [Float::NAN, Float::NAN].uniq.size
  C
  hand '-', <<~'C'
    [1, 1.0, 2] - [1]
    [[1]] - [[1]]
    (1..30).to_a - (2..29).to_a
  C
  hand 'delete', <<~'C'
    r = [1, 2, 1.0]; r.delete(1); r
    [1].delete(5) { |x| [x] }
    ["a"].delete("a")
  C
  hand 'permutation', <<~'C'
    [1, 2, 3].permutation.to_a.size
    [1, 2, 3].permutation(2).size
    [1, 2, 3].permutation(9).to_a
    [1, 2, 3].permutation(0).to_a
    (1..20).to_a.permutation.size
  C
  hand 'combination', <<~'C'
    [1, 2, 3, 4].combination(2).to_a
    (1..40).to_a.combination(20).size
    [1, 2].combination(0).to_a
    r = [1, 2, 3]; r.combination(2) { |c| y << c; r.clear }
  C
end
