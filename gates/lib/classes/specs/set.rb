ClassSpec.define 'Set' do
  helper 'SubSet', 'class SubSet < Set; end'
  helper 'Node', 'class Node; attr_reader :n; def initialize(n); @n = n; end; def hash; @n % 2; end; def eql?(o); Node === o && o.n == @n; end; def inspect; "Node(#{@n})"; end; end'
  kind('mutation', 'r << 99', 'r.delete(1)', 'r.clear', 'r << 1', 'r.add([1])')
  kind('set') do
    case rng.rand
    when 0..0.55 then "Set[#{Array.new(rng.rand(0..6)) { rng.rand(0..7) }.join(', ')}]"
    when 0.55..0.75 then "Set[#{items(:elem, 6)}]"
    else pick(['Set[]', 'Set[1, 2, 3]', 'Set[Set[1], Set[2, Set[3]], 4]', 'Set["a", "b"]', 'Set[1, 1.0, 1r]', 'Set[nil, false]', 'SubSet[1, 2]', 'Set["a", "a".dup].compare_by_identity',
               'Set[1, 2].compare_by_identity', 'Set[Node.new(1), Node.new(3), Node.new(1)]', 'Set[[1, 2], [2, 1]]', 'Set[Float::NAN, 0.5]', 'Set[3, 1, 2]', 'Set.new([5, 6])']) end
  end
  recv { value('set') }
  # another set, sometimes something else that has each, sometimes neither
  kind('other') { chance(0.62) ? value('set') : k_enum }
  kind('strict') { chance(0.85) ? value('set') : k_enum }
  kind('el') { chance(0.75) ? rng.rand(0..7).to_s : pick([k_elem, k_any, 'Set[1]', 'Node.new(3)', '1.0']) }
  kind('sep') { chance(0.7) ? pick(['", "', '""', '"-"', 'nil']) : k_str }

  sigs <<~S
    .[]: el*
    & | + - ^ union intersection difference subtract: other
    <=> == eql? < <= > >= subset? superset? proper_subset? proper_superset?: strict
    disjoint? intersect?: other
    === include? member? add add? << delete delete?: el
    merge join: other* | other
    join: | sep | sep
    each delete_if keep_if select! filter! reject!: &test!
    map! collect!: &map!
    classify: &key!
    divide: &key! | &relation!
    clear compare_by_identity compare_by_identity? empty? flatten flatten! hash inspect to_s length size reset to_a to_set:
    replace initialize_copy: other
    initialize: | other | other &map | ary
  S
  # a Set that holds itself has a different hash each time
  shape 'hash'

  hand 'hash', <<~C
    Set[1, 2].hash == Set[2, 1].hash
    Set[1].hash == Set[2].hash
    Set[Set[1]].hash == Set[Set[1]].hash
    {Set[1, 2] => 5}[Set[2, 1]]
  C
  hand 'inspect', <<~C
    r = Set[1]; r << r; r.inspect
    Set[Set[], [Set[1]]].inspect
    SubSet[1].inspect
  C
  hand 'to_s', <<~'C'
    r = Set[1]; r << r; r.to_s
  C
  hand 'flatten', <<~C
    r = Set[1]; r << r; r.flatten
    Set[Set[Set[1]], Set[1, 2]].flatten
    Set[SubSet[1]].flatten.class
  C
  across '|', 'Set[0.0] | Set[-0.0]'
  hand 'add', <<~C
    r = Set[1, 2, 3]; r.each { |x| r << x + 10 }
    r = Set["a"]; s = "b"; r.add(s); s << "c"; r.include?("bc")
    r = Set[]; s = "b"; r.add(s); r.first.frozen?
  C
  hand 'reset', <<~C
    r = Set[[1], [2]]; r.each { |a| a[0] = 1 }; r.reset
    r = Set[[1], [2]].freeze; r.reset
  C
  hand 'divide', <<~C
    Set[1, 3, 4, 6, 9, 10, 11].divide { |i, j| (i - j).abs == 1 }
    Set[1, 2, 3, 4].divide { |i| i % 3 }
    Set[].divide { |i, j| true }
  C
  hand 'compare_by_identity', <<~C
    r = Set["a"]; r.compare_by_identity; r.include?("a")
    r = Set[]; r.compare_by_identity; r << "a".dup << "a".dup; r.size
    Set[1].compare_by_identity == Set[1]
    Set[1].compare_by_identity.inspect
  C
  hand '==', <<~'C'
    Set[1] == SubSet[1]
    Set[[1]] == Set[[1.0]]
    Set[1] == [1]
  C
  hand '<=>', <<~'C'
    Set[1, 2] <=> Set[1]
    Set[1] <=> Set[2]
    Set[1] <=> [1]
  C
  hand 'initialize', <<~C
    Set.new([1, 2, 3]) { |x| x * 10 }
    Set.new(1..4)
    Set.new({a: 1})
    Set.new(5)
    Set.new(nil) { |x| y << x }
    SubSet.new([1]).class
    Set.new([1, 2]).dup << 3
    Set[1].freeze.dup << 2
    Set[1].freeze.clone << 2
  C
end
