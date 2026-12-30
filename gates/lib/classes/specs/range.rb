ClassSpec.define 'Range' do
  helper 'SubRange', 'class SubRange < Range; end'
  # endless and huge ranges are only used where the method ends
  kind('finite') do
    a, b = rng.rand(-4..5), rng.rand(-4..8)
    case rng.rand
    when 0..0.55 then "(#{a}#{pick(%w[.. .. ...])}#{b})"
    else pick(['("a".."e")', '("a"..."e")', '("az".."bc")', '("08".."11")', '("a".."ad")', '("b".."a")', '(:a..:d)', '(1..3.5)', '(1.5..4)', '(1.0..2.0)', '(1/2r..3)', '(Cmp.new(1)..Cmp.new(4))', '(Cmp.new(1)...Cmp.new(4))', '(2**62..2**62+2)',
               '(2**64..2**64+3)', '(1...1)', '(5..1)', '(0..0)', '(0.5..0.5)', '(1..3.0)', '(1...3.5)', 'Range.new(1, 4)', 'SubRange.new(1, 3)', '(-2**63..-2**63+2)', '("a".."a")', '(""..."")']) end
  end
  kind('open') { pick(['(1..)', '(-3...)', '(..3)', '(...3)', '(nil..nil)', '("a"..)', '(.."c")', '(1.5..)', '(..2.5)', '(nil...nil)', '(0..2**64)', '(0...2**70)', '(0..Float::INFINITY)', '(-Float::INFINITY..3)', '(Cmp.new(1)..)']) }
  recv { chance(0.72) ? value('finite') : value('open') }
  recv_for('to_a entries to_set') { chance(0.93) ? value('finite') : pick(['(1..)', '(nil..nil)', '(..3)', '("a"..)']) }
  recv_for('inspect to_s hash') { value(pick(%w[finite open])) }
  recv_for('reverse_each') { chance(0.93) ? value('finite') : pick(['(nil..nil)', '(1.5..)', '(1..)', '(..2.5)']) }
  recv_for('last') { chance(0.88) ? value('finite') : pick(['(1..)', '(nil..nil)', '(1.5..)', '(..3)']) }
  recv_for('each') { chance(0.85) ? value('finite') : pick(['(..3)', '(nil..nil)', '(1.5..)', '(..2.5)', '(.."c")']) }
  recv_for('bsearch') { chance(0.7) ? "(#{rng.rand(-9..3)}#{pick(%w[.. ...])}#{rng.rand(3..40)})" : pick(['(0.0..10.0)', '(0.0...1.0)', '(0..2**70)', '("a".."c")', '(-Float::INFINITY..Float::INFINITY)', '(1..3.5)', '(5..1)']) }
  recv_for('min max minmax count') { chance(0.9) ? value('finite') : pick(['(..3)', '(nil..nil)', '(1.5..)']) }
  recv_for('step %') { chance(0.75) ? value('finite') : pick(['(1..)', '(1.0..)', '("a"..)', '(..3)', '(0..2**70)', '(0.0..1.0)', '(1.0...2.0)', '(1.5..)']) }

  kind('other') { chance(0.88) ? value(pick(%w[finite open])) : k_any }
  kind('val') { chance(0.82) ? pick([rng.rand(-5..9).to_s, '2.5', '"c"', '"bb"', ':b', '1', '3', '4']) : pick(['nil', 'Cmp.new(2)', '2**64', 'Float::NAN', 'Object.new', '(1..2)', '(2..3)', '"abc"', '-Float::INFINITY']) }
  kind('by') { chance(0.8) ? pick(%w[1 2 3 0.5 1 2 (1/2r) 2.0]) : pick(%w[0 -1 nil "a" 0.0 -0.5 ToInt.new(2) :a 2**64]) }
  kind('count') { chance(0.88) ? rng.rand(0..5).to_s : pick(%w[-1 nil 1.9 ToInt.new(2) 2**64 "2"]) }
  kind('edge') { chance(0.85) ? pick([rng.rand(-3..6).to_s, k_float, '"a"', '"d"', 'nil', '2.5']) : k_any }
  kind('flag') { pick(%w[true false nil 1]) }

  sigs <<~S
    % : by
    step: by &until | by >.first(4) | by >.inspect | by >.size | &until | >.first(3) | by >.class
    == eql?: other
    === cover? include? member?: val | val | other
    begin end exclude_end? hash inspect minmax to_s size:
    to_a entries to_set: | | >.size
    bsearch: &bs!
    clamp: edge edge | other
    count: | val | &test
    each reverse_each: &until | &map! | >.first(4) | >.size
    first last: | count | count
    max min: | | count | &cmp | count &cmp
    overlap?: other
    initialize: edge edge | edge edge flag
    initialize_copy: other
  S
  shape 'hash'

  hand 'hash', <<~'C'
    (1..2).hash == (1..2).hash
    (1..2).hash == (1...2).hash
    (1..2).eql?(1.0..2.0)
    (1..2) == (1.0..2.0)
    {(1..2) => 3}[1..2]
  C
  hand '%', <<~'C'
    ((1..10) % 3).to_a
    ((1..) % 3).first(2)
    ((1..10) % 3).inspect
    ((1.0..2.0) % 0.5).to_a
    ((1..10) % 3) == (1..10).step(3)
  C
  hand 'step', <<~C
    (1..10).step(3) { |x| y << x }
    (1..10).step(3).to_a
    (1.0..2.0).step(0.5).to_a
    (1.0..2.0).step(0.1).to_a
    ("a".."e").step(2).to_a
    ("a".."aaa").step("a").to_a
    (1..10).step(0)
    (1..10).step(-1).to_a
    (10..1).step(-3).to_a
    ("a"..).step(2).first(2)
    (1..).step(5).first(2)
    ([]..).step([1]).first(3)
    (1..3).step { |x| y << x }
    ("a".."c").step { |x| y << x }
  C
  across 'step', <<~C
    (Time.at(0).utc..Time.at(3).utc).step(1).to_a
    (Time.at(0)..Time.at(3)).step
  C
  hand 'size', <<~'C'
    (1..3).size
    (1...3).size
    (1..).size
    (..1).size
    (0.5..3).size
    (1..3.9).size
    ("a".."c").size
    (3..1).size
    (nil..nil).size
  C
  hand 'count', <<~'C'
    (1..).count
    (..1).count
    (1..2**70).count
    (1..10).count(3)
    (1..10).count(&:even?)
    ("a".."c").count
  C
  hand 'first', <<~'C'
    (1..).first(3)
    (1..).first
    (..1).first
    (1.5..3).first
    (1.5..3).first(1)
    ("a"..).first(2)
    (3..1).first
  C
  hand 'last', <<~'C'
    (1..3).last
    (1...3).last
    (1...3).last(1)
    (1..).last
    (1..).last(2)
    (..3).last
  C
  hand 'max', <<~'C'
    (1..3).max
    (1...3).max
    (1...3.5).max
    (1..3.5).max
    (1..).max
    (..3).max
    (3..1).max
    (1..3).max { |a, b| b <=> a }
    (1.0...2.0).max
    ("a".."c").max
    (1..2**70).max
  C
  hand 'min', <<~'C'
    (1..3).min
    (1..).min
    (..3).min
    (3..1).min
    (1..2**70).min
    (1..).min(2)
  C
  hand 'minmax', <<~'C'
    (1..3).minmax
    (1..).minmax
    (3..1).minmax
    (1.0..2.5).minmax
    (1...3.5).minmax
  C
  hand 'include?', <<~'C'
    ("a".."z").include?("bb")
    ("a".."z").cover?("bb")
    ("a".."z") === "bb"
    (1..).include?(5)
    (nil..nil).include?(1)
    ("a"..).include?("b")
  C
  across 'include?', <<~'C'
    (Time.at(0)..Time.at(5)).include?(Time.at(2))
  C
  hand 'cover?', <<~'C'
    (1..5).cover?(2..3)
    (1..5).cover?(2..)
    (1...5).cover?(2..5)
    (1...5).cover?(2...5)
    (1..5).cover?(3..2)
    (1...5).cover?(1..4)
    (1..5.0).cover?(2...6)
  C
  hand 'overlap?', <<~'C'
    (1..3).overlap?(3..5)
    (1...3).overlap?(3..5)
    (1..3).overlap?(5..4)
    (1..).overlap?(..1)
    (1..3).overlap?(3)
  C
  hand 'each', <<~'C'
    (1..).each { |x| y << x; break if x > 3 }
    (2**63 - 1..2**63 + 1).each { |x| y << x }
    (1.5..3).each { |x| y << x }
    (1..3.5).each { |x| y << x }
    ("a"..).each { |x| y << x; break if x == "d" }
    (..3).each { |x| y << x }
  C
  hand 'reverse_each', <<~'C'
    (1..3).reverse_each { |x| y << x }
    (..3).reverse_each { |x| y << x; break if x < 0 }
    (1..).reverse_each { |x| y << x }
    (1..).reverse_each.size
    (..3).reverse_each.size
    ("a".."c").reverse_each { |x| y << x }
  C
  hand 'initialize', <<~'C'
    Range.new(1, 3)
    Range.new(1, 3, true)
    Range.new(1, "a")
    Range.new(nil, nil)
    Range.new(1)
    Range.new(Object.new, Object.new)
    (1..3).frozen?
    SubRange.new(1, 3).frozen?
    r = (1..2); r.send(:initialize, 3, 4)
    Range.new(1, 2, 3).exclude_end?
  C
  hand 'initialize_copy', <<~'C'
    (1..3).dup
    (1..3).clone.frozen?
    (1..3).dup.frozen?
    SubRange.new(1, 2).dup.class
  C
  hand 'clamp', <<~'C'
    (1..10).clamp(3, 7)
    (1...10).clamp(3, 7)
    (1..10).clamp(3..7)
    (1..10).clamp(20..30)
    (1..).clamp(..5)
    (1..10).clamp(7, 3)
    (1..10).clamp(3...7)
    (1..10).clamp(nil, 5)
  C
  hand 'bsearch', <<~'C'
    (0..100).bsearch { |x| x * x >= 50 }
    (0.0..10.0).bsearch { |x| x >= 3.7 }
    (0..).bsearch { |x| x > 10**20 }
    (..0).bsearch { |x| x >= -1000 }
    (0..4).bsearch { |x| 2 <=> x }
    (0.0..Float::INFINITY).bsearch { |x| x >= 1e10 }
    ("a".."c").bsearch { true }
  C
  hand 'to_a', <<~'C'
    (1..).to_a
    (..1).to_a
    ("a".."e").to_a
    ("9".."11").to_a
    ("a".."b").each_slice(1).to_a
    [*1..3, *"a".."c"]
  C
  hand 'to_set', <<~'C'
    (1..3).to_set
    (1..).to_set
    (1..3).to_set.class
  C
  hand '==', <<~'C'
    (1..2) == (1...2)
    (1..2) == Range.new(1, 2)
    (1..2) == SubRange.new(1, 2)
    (1..nil) == (1..)
  C
end

ClassSpec.define 'Enumerable' do
  helper 'Pt', 'Pt = Struct.new(:x, :y, :z)'
  helper 'Args', 'class Args; include Enumerable; def each(*a); return to_enum(:each, *a) unless block_given?; yield(*a); yield 5; yield; end; def inspect; "Args"; end; end'
  # The point is the module's own methods, so mostly hosts that override none of them. Each2 yields two values at a time.
  kind('host') do
    case rng.rand
    when 0..0.5 then "Each.new(#{Array.new(rng.rand(0..6)) { rng.rand(-3..9) }.join(', ')})"
    when 0.5..0.62 then "Each.new(#{items(:elem, 5)})"
    when 0.62..0.72 then "Each2.new(#{Array.new(rng.rand(0..4)) { rng.rand(-3..9) }.join(', ')})"
    when 0.72..0.8 then "Each.new(#{Array.new(rng.rand(0..5)) { k_word }.join(', ')})"
    else pick(['Pt.new(3, 1, 2)', '[3, 1, 2].each', '{a: 1, b: 2}.each', '[4, 5, 6].each_with_index', '"a,b".each_char', 'Each.new([1, 2], [3, 4])', 'Each.new([1, [2, 3]], 4)', 'Each.new(["a", 1], ["b", 2])', 'Each.new(0.1, 0.2, 0.3)', '(1..4).each_slice(2)', 'Args.new', 'Each.new(nil, false)']) end
  end
  recv { value('host') }
  plain_refuses(/Args/) # yields nothing at all, which hardly any each does
  recv_for('to_h') { pick(['Each.new([1, 2], [3, 4])', 'Each2.new(3, 4)', '[[1, 2]].each', 'Each.new([1, 2], 3)', 'Each.new([1, 2, 3])', 'Each.new', 'Each.new(ToAry.new([1, 2]))', 'Each.new(["a", 1], ["a", 2])', "Each.new([#{k_elem}, #{k_elem}], [#{k_elem}, 5])", value('host')]) }
  recv_for('sum') { pick(["Each.new(#{Array.new(4) { k_real }.join(', ')})", 'Each.new(0.1, 0.2, 0.3)', 'Each.new("a", "b")', 'Each.new([1], [2])', 'Each.new(1, 2.5, 3r)', 'Each.new(3, 1i)', 'Each.new(1e100, 1.0, -1e100)', 'Each.new(1, 2, 3)', 'Each.new(2**62, 2**62)']) }
  kind('count') { chance(0.88) ? rng.rand(0..5).to_s : pick(%w[-1 nil 1.9 ToInt.new(2) 2**64 "2"]) }
  keep_count 'cycle'
  kind('size') { chance(0.88) ? rng.rand(1..4).to_s : pick(%w[0 -1 nil 1.9 ToInt.new(2) 2**64 "2"]) }
  kind('rounds') { chance(0.9) ? rng.rand(-1..3).to_s : pick(%w[1.9 ToInt.new(2) "2" :a]) }
  kind('pattern') { chance(0.9) ? pick(['Integer', 'String', '(1..3)', '1', 'nil', '/a/', 'Numeric', 'Same.new(2)', '->(x) { x.to_s.size == 1 }', '"a"', 'Array']) : k_any }
  kind('init') { chance(0.8) ? pick(%w[0 0.0 1 10 0r]) : pick(['"x"', '[]', 'nil', '1i', '2**64']) }
  kind('op') { pick(%w[:+ :+ :* "+" :nope :<=> :max nil 3]) }
  kind('memo') { pick(['[]', '{}', '"m"', '0', 'nil', 'y']) }
  kind('ifnone') { pick(['nil', '->() { :none }', 'proc { 0 }', '3']) }
  kind('tally') { chance(0.8) ? pick(['{}', '{1 => 5}', '{"a" => 1}', '{3 => 2**64}', 'Hash.new(2)']) : pick(['{1 => "x"}', '{1 => 2}.freeze', 'nil', '5', 'ToHash.new({1 => 1})']) }

  sigs <<~S
    all? any? none? one?: | &test | &test | pattern
    chain: enum* | enum >.to_a | enum enum >.size | >.inspect
    chunk: &key! >.to_a | &key! >.inspect
    chunk_while slice_when: &order >.to_a | &order >.to_a | &order >.inspect
    slice_before slice_after: pattern >.to_a | &test >.to_a | &test >.inspect | pattern &test
    collect map flat_map collect_concat: &map!
    compact lazy minmax to_set entries:
    count find_index: | elem | &test | elem
    cycle: &until | rounds &map! | rounds >.first(5) | size >.size
    detect find: &test! | ifnone &test
    drop take: count
    drop_while take_while filter find_all select reject filter_map partition: &test!
    each_cons each_slice: size &map! | size >.to_a | size >.size
    each_entry each_with_index reverse_each: &map!
    each_with_object: memo &fold!
    first: | count
    grep grep_v: pattern | pattern &map
    group_by min_by max_by minmax_by: &key!
    sort_by: &sortkey!
    min_by max_by: &key! | count &key
    include? member?: elem
    inject reduce: &fold | elem &fold | op | elem op
    max min: | | count | &cmp | count &cmp
    minmax sort: | &cmp
    sum: | init | &key | init &key
    tally: | | tally
    to_a: | | elem
    to_h: | &topair | &topair | &pair
    uniq: | &key
    zip: enum | enum enum | enum &map | ary
  S

  hand 'each_entry', <<~'C'
    Args.new.each_entry { |x| y << x }
    Args.new.each_entry(1, 2).to_a
    Each2.new(7).each_entry { |x| y << x }
  C
  hand 'to_a', <<~'C'
    Args.new.to_a(1, 2)
    Each2.new(7, 8).to_a
  C
  hand 'map', <<~'C'
    Each2.new(7, 8).map { |a| a }
    Each2.new(7, 8).map { |a, b| [b, a] }
    Each2.new(7, 8).map { |*a| a }
    Each.new([1, 2]).map { |a, b| b }
    Each.new([1, 2]).map(&->(a) { a })
  C
  hand 'inject', <<~'C'
    Each.new(1, 2, 3).inject(:+)
    Each.new(1, 2, 3).inject(10, :*)
    Each.new.inject(:+)
    Each.new(1, 2).inject
    Each.new(1, 2).inject(1, :+) { }
    Each.new(2**62, 2**62).inject(:+)
    Each.new(1, 2, 3).inject { |a, b| y << [a, b]; a - b }
    Each.new(5).inject { |a, b| 1 }
  C
  hand 'each_with_index', <<~'C'
    Each2.new(7, 8).each_with_index { |a, i| y << [a, i] }
    Each2.new(7, 8).each_with_index.to_a
    Args.new.each_with_index(1, 2).to_a
  C
  hand 'chunk', <<~'C'
    Each.new(1, 1, 2, 3, 3).chunk { |x| x.odd? }.to_a
    Each.new(1, 2, 3).chunk { |x| x == 2 ? :_separator : true }.to_a
    Each.new(1, 1).chunk { |x| :_alone }.to_a
    Each.new(1).chunk { |x| :_zork }.to_a
    Each.new(1, nil).chunk { |x| x }.to_a
  C
  hand 'lazy', <<~'C'
    Each.new(1, 2).lazy.inspect
    Each.new(1, 2).lazy.size
  C
  across 'lazy', <<~'C'
    Each.new(1, 2, 3).lazy.map { |x| y << x; x * 2 }.first(2)
  C
  hand 'sort_by', <<~'C'
    Each.new(3, 1, 2).sort_by { |x| -x }
    Each2.new(3, 1).sort_by { |a, b| a }
  C
  across 'sort_by', <<~'C'
    Each.new(1, "a").sort_by { |x| x }
  C
  hand 'zip', <<~'C'
    Each.new(1, 2, 3).zip([4, 5].each)
    Each.new(1, 2).zip(Each.new(3, 4))
    Each.new(1, 2).zip(1..)
    Each.new(1).zip(5)
  C
  hand 'tally', <<~'C'
    Each.new(1, 1.0, 1, "a", "a").tally
    h = {1 => 1}; Each.new(1, 2).tally(h); h
    Each2.new(1, 1).tally
  C
  hand 'first', <<~'C'
    Each.new(1, 2, 3).first
    Each2.new(1).first
    Each2.new(1).first(1)
    Each.new.first
    Each.new(1, 2).first(-1)
  C
  hand 'sum', <<~'C'
    Each.new(0.1, 0.2, 0.3).sum
    Each.new(0.1, 0.2, 0.3, 0.4, 0.5, 0.6).sum
    Each.new("a").sum
    Each.new("a").sum("")
    Each.new(3.0, 1.3).sum(0.0)
  C
  hand 'chain', <<~'C'
    Each.new(1).chain([2], 3..4).to_a
    Each.new(1).chain([2]).size
    Each.new(1).each_entry + [2]
    (Each.new(1).each_entry + [2]).to_a
    Each.new(1).chain(5).to_a
  C
  hand 'cycle', <<~'C'
    Each.new(1, 2).cycle(2) { |x| y << x }
    Each.new.cycle { |x| y << x }
    Each.new(1).cycle(-1) { |x| y << x }
    Each.new(1).cycle(2).size
  C
  hand 'max', <<~'C'
    Each.new(3, 1, 2).max(2)
    Each2.new(3, 1).max
    Each.new(1, 5, 3).max { |a, b| b <=> a }
  C
  across 'max', <<~'C'
    Each.new(1, "a").max
  C
  hand 'to_set', <<~'C'
    Each.new(1, 1, 2).to_set
    Each.new(1).to_set { |x| x + 1 }
  C
  hand 'find_index', <<~'C'
    Each2.new(7, 8).find_index([8, 1])
    Each2.new(7, 8).find_index { |a, b| b == 1 }
  C
end

ClassSpec.define 'Enumerator::Lazy' do
  nick 'Lazy'
  recv do
    base = pick(["#{k_ints}", k_ints, k_mixed, '(1..6)', '[[1, 2], [3, 4]]', '["a", "b", "c"]', 'Each.new(3, 1, 2)', '{a: 1, b: 2}', 'Each2.new(5, 6)', '[1, nil, 2, nil]', '[[1], [2, [3]]]'])
    "#{base}.lazy#{pick(['', '', '', '.map { |x| [x] }', '.select { |x| y << x; x }', '.reject(&:nil?)', '.take(3)', '.with_index', '.drop(1)'])}"
  end
  kind('count') { chance(0.88) ? rng.rand(0..5).to_s : pick(%w[-1 nil 1.9 ToInt.new(2) 2**64 "2"]) }
  kind('rounds') { chance(0.9) ? rng.rand(-1..3).to_s : pick(%w[1.9 ToInt.new(2) "2" :a]) }
  kind('pattern') { chance(0.9) ? pick(['Integer', 'String', '(1..3)', '1', 'nil', '/a/', 'Numeric', 'Same.new(2)', '->(x) { x.to_s.size == 1 }', 'Array']) : k_any }
  kind('offset') { chance(0.85) ? pick(%w[0 1 5 -2 nil]) : pick(%w[1.5 "1" 2**64 ToInt.new(3)]) }
  kind('meth') { chance(0.85) ? pick(%w[:each :map :each_slice :size :select :with_index]) : pick(%w["map" nil 3 :nope]) }
  # `.first` stops early, so what reached the block shows how lazy it is
  sigs <<~S
    collect map collect_concat flat_map filter_map: &map >.first(2) | &map >.to_a | &map >.inspect
    filter find_all select reject take_while drop_while: &test >.first(2) | &test >.to_a | &test >.inspect
    chunk: &key >.to_a | &key >.first(1)
    chunk_while slice_when: &order >.to_a | &order >.first(1)
    slice_before slice_after: pattern >.to_a | &test >.to_a | &test >.first(1)
    compact eager lazy: | >.to_a | >.class | >.first(2) | >.inspect
    uniq: >.to_a | &key >.to_a | &key >.first(2) | >.inspect
    tap_each: &map >.first(2) | &map >.to_a | &map >.inspect
    drop take: count >.to_a | count >.first(2) | count >.inspect | count >.size
    each_with_index: >.to_a | &map >.first(2) | &map >.to_a | >.inspect
    with_index: >.to_a | offset >.to_a | offset &fold >.to_a | offset &fold >.first(2)
    grep grep_v: pattern >.to_a | pattern &map >.first(2) | pattern &map >.to_a
    zip: enum >.to_a | enum enum >.first(2) | enum >.inspect
    enum_for to_enum: | meth >.inspect | meth count >.first(2) | meth >.class
    force: | | elem
    initialize: enum &conflict >.first(3) | enum
  S
  recv_for('initialize', '[1, 2, 3].lazy')

  hand 'map', <<~'C'
    (1..).lazy.map { |x| y << x; x * 2 }.first(3)
    (1..).lazy.map { |x| x * 2 }.select { |x| x % 3 == 0 }.first(3)
    [1].lazy.map
    (1..3).lazy.map { |x| x }.size
    (1..).lazy.map { |x| x }.size
  C
  hand 'select', <<~'C'
    (1..).lazy.select(&:even?).map { |x| x * x }.reject { |x| x % 3 == 0 }.first(3)
    (1..3).lazy.select(&:even?).size
    [1].lazy.select
  C
  hand 'take', <<~'C'
    (1..).lazy.take(3).to_a
    (1..).lazy.take(3).size
    (1..).lazy.take(0).to_a
    (1..).lazy.map { |x| y << x; x }.take(2).to_a
    r = (1..).lazy.take(2); [r.to_a, r.to_a]
  C
  hand 'take_while', <<~'C'
    (1..).lazy.take_while { |x| x < 4 }.to_a
  C
  hand 'drop', <<~'C'
    (1..).lazy.drop(3).first(2)
    (1..5).lazy.drop(2).size
    r = (1..4).lazy.drop(2); [r.to_a, r.to_a]
  C
  hand 'drop_while', <<~'C'
    (1..).lazy.drop_while { |x| x < 4 }.first(2)
  C
  hand 'uniq', <<~'C'
    (1..).lazy.map { |x| x % 3 }.uniq.first(3)
  C
  hand 'flat_map', <<~'C'
    (1..).lazy.flat_map { |x| [x, [x]] }.first(5)
    (1..3).lazy.flat_map { |x| x }.to_a
    (1..2).lazy.flat_map { |x| ToAry.new([x]) }.to_a
    (1..2).lazy.flat_map { |x| [x].lazy }.to_a
  C
  hand 'zip', <<~'C'
    (1..).lazy.zip(4..).first(2)
    (1..3).lazy.zip([4]).to_a
    (1..3).lazy.zip(5)
    (1..2).lazy.zip([3, 4]) { |a| y << a }
  C
  hand 'eager', <<~'C'
    (1..).lazy.eager.class
    (1..3).lazy.map { |x| x + 1 }.eager.map { |x| x }.class
  C
  hand 'compact', <<~'C'
    [1, nil, 2].lazy.compact.first(2)
    [1, nil].lazy.compact.size
  C
  hand 'with_index', <<~'C'
    (1..).lazy.with_index.first(2)
    (1..).lazy.with_index(5).map { |x, i| x * i }.first(2)
    (1..3).lazy.with_index { |x, i| y << [x, i] }.to_a
  C
  hand 'filter_map', <<~'C'
    (1..).lazy.filter_map { |x| x * 2 if x.even? }.first(3)
  C
  hand 'chunk_while', <<~'C'
    [1, 2, 4, 5].lazy.chunk_while { |a, b| b == a + 1 }.to_a
    [1, 2, 4, 5].lazy.chunk_while { |a, b| b == a + 1 }.class
  C
  hand 'initialize', <<~'C'
    Enumerator::Lazy.new([1, 2, 3]) { |yielder, x| yielder << x * 2 if x > 1 }.to_a
    Enumerator::Lazy.new([1, 2, 3], 7) { |yielder, x| yielder << x }.size
    Enumerator::Lazy.new([1, 2])
    Enumerator::Lazy.new
    Enumerator::Lazy.new([1, 2]) { |yl, x| yl.yield(x, 1) }.to_a
  C
  hand 'to_enum', <<~'C'
    (1..).lazy.to_enum(:each_slice, 2).first(2)
    (1..4).lazy.to_enum(:each_slice, 2).map { |x| x.sum }.to_a
    (1..4).lazy.each_slice(2).class
    (1..4).lazy.to_enum(:each_slice, 2) { 42 }.size
  C
  hand 'lazy', <<~'C'
    r = [1].lazy; r.lazy.equal?(r)
  C
  hand 'force', <<~'C'
    (1..3).lazy.map { |x| x + 1 }.force
  C
end
