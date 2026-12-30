ClassSpec.find('Hash').usual <<~'C'
  .[];; Hash[[[:a, 1], [:b, 2]]];; Hash[:a, 1, :b, 2];; Hash[{a: 1}];; Hash[]
  .new;; Hash.new;; Hash.new(0)[:x];; Hash.new { |h, k| h[k] = [] }[:x];; h = Hash.new { |h, k| h[k] = k * 2 }; h[3]; h
  .try_convert;; Hash.try_convert({a: 1});; Hash.try_convert([1]);; Hash.try_convert(nil)
  .ruby2_keywords_hash;; Hash.ruby2_keywords_hash({a: 1});; Hash.ruby2_keywords_hash({})
  .ruby2_keywords_hash?;; Hash.ruby2_keywords_hash?({a: 1});; Hash.ruby2_keywords_hash?(Hash.ruby2_keywords_hash({a: 1}))
  < <= > >=;; {a: 1}.NAME({a: 1, b: 2});; {a: 1, b: 2}.NAME({a: 1});; {a: 1}.NAME({a: 1});; {a: 1}.NAME({a: 2})
  == eql?;; {a: 1}.NAME({a: 1});; {a: 1}.NAME({a: 2});; {a: 1, b: 2}.NAME({b: 2, a: 1});; {}.NAME({});; {a: 1}.NAME(1)
  [];; {a: 1}[:a];; {a: 1}[:b];; {"x" => 2}["x"];; {1 => "one"}[1];; {nil => 3}[nil]
  []= store;; r = {}; r.NAME(:a, 1); r;; r = {a: 1}; r.NAME(:a, 2); r;; r = {a: 1}; r.NAME("b", [1]); r
  any?;; {a: 1}.any?;; {}.any?;; {a: 1, b: 2}.any? { |k, v| v > 1 };; {a: 1}.any? { |k, v| v > 1 }
  assoc;; {a: 1, b: 2}.assoc(:b);; {a: 1}.assoc(:z);; {"x" => 1}.assoc("x")
  rassoc;; {a: 1, b: 2}.rassoc(2);; {a: 1}.rassoc(9);; {a: "x"}.rassoc("x")
  clear;; r = {a: 1}; r.NAME;; r = {}; r.NAME;; r = {a: 1, b: 2}; r.NAME.size
  compact;; {a: 1, b: nil}.NAME;; {a: 1}.NAME;; {}.NAME;; {a: false}.NAME
  compact!;; r = {a: 1, b: nil}; r.NAME;; r = {a: 1}; r.NAME;; r = {}; r.NAME
  compare_by_identity;; r = {}; r.NAME;; r = {a: 1}; r.NAME[:a];; r = {a: 1}; r.NAME.compare_by_identity?
  compare_by_identity?;; {}.NAME;; {a: 1}.NAME;; {}.compare_by_identity.NAME
  deconstruct_keys;; {a: 1}.NAME([:a]);; {a: 1}.NAME(nil);; case {a: 1, b: 2}; in {a:}; a; end
  default;; Hash.new(5).default;; {}.default;; Hash.new { 1 }.default
  default=;; r = {}; r.default = 5; r[:x];; r = Hash.new(1); r.default = nil; r[:x];; r = {}; r.default = 7
  default_proc;; {}.default_proc;; Hash.new(1).default_proc;; Hash.new { |h, k| k }.default_proc.call({}, 4)
  default_proc=;; r = {}; r.default_proc = proc { |h, k| k.to_s }; r[:x];; r = Hash.new { 1 }; r.default_proc = nil; r[:x];; r = {}; r.default_proc = 5
  delete;; r = {a: 1, b: 2}; r.delete(:a);; r = {a: 1}; r.delete(:z);; r = {a: 1}; r.delete(:z) { |k| "no #{k}" }
  delete_if reject! select! filter! keep_if;; r = {a: 1, b: 2, c: 3}; r.NAME { |k, v| v > 1 };; r = {a: 1}; r.NAME { |k, v| v > 1 };; r = {a: 1}; r.NAME { true };; r = {}; r.NAME { true }
  reject select filter;; {a: 1, b: 2, c: 3}.NAME { |k, v| v > 1 };; {a: 1, b: 2}.NAME { |k, v| k == :a };; {}.NAME { true };; {a: 1}.NAME.to_a
  dig;; {a: {b: 1}}.dig(:a, :b);; {a: 1}.dig(:z);; {a: [1, 2]}.dig(:a, 1);; {a: 1}.dig(:a, :b)
  each each_pair;; {a: 1, b: 2}.NAME { |k, v| y << [k, v] };; {a: 1}.NAME { |x| y << x };; {}.NAME { |k, v| y << k };; {a: 1}.NAME.to_a
  each_key each_value;; {a: 1, b: 2}.NAME { |x| y << x };; {}.NAME { |x| y << x };; {a: 1, b: 2}.NAME.to_a
  empty?;; {}.NAME;; {a: 1}.NAME;; {nil => nil}.NAME
  except;; {a: 1, b: 2}.NAME(:a);; {a: 1}.NAME(:z);; {a: 1, b: 2, c: 3}.NAME(:a, :c)
  slice;; {a: 1, b: 2}.NAME(:a);; {a: 1}.NAME(:z);; {a: 1, b: 2, c: 3}.NAME(:c, :a)
  fetch;; {a: 1}.fetch(:a);; {a: 1}.fetch(:z);; {a: 1}.fetch(:z, 0);; {a: 1}.fetch(:z) { |k| k.to_s }
  fetch_values;; {a: 1, b: 2}.NAME(:a, :b);; {a: 1}.NAME(:z);; {a: 1}.NAME(:a, :z) { |k| k }
  values_at;; {a: 1, b: 2}.NAME(:a, :b);; {a: 1}.NAME(:z, :a);; {a: 1}.NAME
  flatten;; {a: 1, b: 2}.flatten;; {a: [1, 2]}.flatten;; {a: [1, 2]}.flatten(2)
  freeze;; {a: 1}.NAME;; {a: 1}.NAME.frozen?;; r = {a: 1}; r.NAME; r[:b] = 2
  has_key? include? key? member?;; {a: 1}.NAME(:a);; {a: 1}.NAME(:z);; {"a" => 1}.NAME("a");; {a: nil}.NAME(:a)
  has_value? value?;; {a: 1}.NAME(1);; {a: 1}.NAME(2);; {a: "x"}.NAME("x")
  key;; {a: 1, b: 2}.key(2);; {a: 1}.key(9);; {a: "x"}.key("x")
  hash;; {a: 1}.hash == {a: 1}.hash;; {a: 1}.hash == {a: 2}.hash;; {{a: 1} => 2}[{a: 1}]
  inspect to_s;; {a: 1}.NAME;; {"a" => 1}.NAME;; {}.NAME;; {1 => nil, :b => [1]}.NAME;; {a: {b: "c"}}.NAME;; {"a b": 1}.NAME
  invert;; {a: 1, b: 2}.NAME;; {a: 1, b: 1}.NAME;; {}.NAME
  keys values;; {a: 1, b: 2}.NAME;; {}.NAME;; {"x" => [1]}.NAME
  length size;; {a: 1, b: 2}.NAME;; {}.NAME;; {a: nil}.NAME
  merge;; {a: 1}.merge({b: 2});; {a: 1}.merge({a: 2});; {a: 1}.merge({a: 2}) { |k, o, n| o + n };; {a: 1}.merge;; {a: 1}.merge({b: 2}, {c: 3})
  merge! update;; r = {a: 1}; r.NAME({b: 2});; r = {a: 1}; r.NAME({a: 2});; r = {a: 1}; r.NAME({a: 2}) { |k, o, n| o + n }
  rehash;; r = {a: 1}; r.NAME;; r = {[1] => 2}; r.keys[0] << 3; r.NAME; r[[1, 3]];; r = {}; r.NAME
  replace;; r = {a: 1}; r.NAME({b: 2});; r = {a: 1}; r.NAME({});; r = {}; r.NAME({a: 1, b: 2})
  shift;; r = {a: 1, b: 2}; r.NAME;; r = {}; r.NAME;; r = {a: 1}; r.NAME
  to_a;; {a: 1, b: 2}.NAME;; {}.NAME;; {"x" => [1]}.NAME
  to_h;; {a: 1}.to_h;; {a: 1, b: 2}.to_h { |k, v| [v, k] };; {a: 1}.to_h { |k, v| [k.to_s, v * 2] };; {}.to_h
  to_hash;; {a: 1}.to_hash;; {}.to_hash;; r = {a: 1}; r.to_hash.equal?(r)
  to_proc;; [:a, :b].map(&{a: 1, b: 2});; {a: 1}.to_proc.call(:a);; {a: 1}.to_proc.call(:z)
  transform_keys;; {a: 1, b: 2}.NAME(&:to_s);; {a: 1}.NAME { |k| k.to_s + "x" };; {a: 1, b: 2}.NAME({a: :c});; {}.NAME(&:to_s)
  transform_keys!;; r = {a: 1, b: 2}; r.NAME(&:to_s);; r = {a: 1}; r.NAME { |k| :z };; r = {a: 1, b: 2}; r.NAME({a: :c})
  transform_values;; {a: 1, b: 2}.NAME { |v| v * 2 };; {a: 1}.NAME(&:to_s);; {}.NAME { |v| v }
  transform_values!;; r = {a: 1, b: 2}; r.NAME { |v| v * 2 };; r = {a: 1}; r.NAME(&:to_s);; r = {}; r.NAME { |v| v }
  initialize;; Hash.new(0);; Hash.new(0)[:a];; h = Hash.new(0); h[:a] += 1; h;; Hash.new { |h, k| k }[:b]
  initialize_copy;; r = {a: 1}; d = r.dup; d[:b] = 2; [r, d];; r = {a: 1}; r.clone;; r = {}; r.send(:initialize_copy, {a: 1})
C

ClassSpec.find('Array').usual <<~'C'
  .[];; Array[1, 2];; Array[];; Array["a", nil]
  .new;; Array.new(3);; Array.new(3, 0);; Array.new(3) { |i| i * 2 };; Array.new([1, 2]);; Array.new
  .try_convert;; Array.try_convert([1]);; Array.try_convert("a");; Array.try_convert(nil)
  &;; [1, 2, 3] & [2, 3, 4];; [1, 1, 2] & [1];; [1] & []
  | union;; [1, 2].NAME([2, 3]);; [1, 1].NAME([]);; [].NAME([1, 1])
  - difference;; [1, 2, 3].NAME([2]);; [1, 1, 2].NAME([1]);; [1].NAME([])
  intersection;; [1, 2, 3].NAME([2, 3, 4]);; [1, 1].NAME([1]);; [1].NAME([])
  intersect?;; [1, 2].NAME([2, 3]);; [1].NAME([2]);; [].NAME([1])
  +;; [1, 2] + [3];; [] + [];; [1] + ["a", nil];; [1] + 2
  *;; [1, 2] * 2;; [1, 2] * ", ";; [1] * 0
  <<;; r = [1]; r << 2;; r = []; r << 1 << 2;; r = []; r << [1]
  <=>;; [1, 2] <=> [1, 3];; [1, 2] <=> [1, 2];; [2] <=> [1, 5];; [1] <=> [1, 2];; [1] <=> 1
  == eql?;; [1, 2].NAME([1, 2]);; [1].NAME([2]);; [].NAME([]);; [1, [2]].NAME([1, [2]]);; [1].NAME(1)
  [] slice;; [1, 2, 3].NAME(0);; [1, 2, 3].NAME(-1);; [1, 2, 3].NAME(9);; [1, 2, 3, 4].NAME(1, 2);; [1, 2, 3, 4].NAME(1..2);; [1, 2, 3].NAME(1..);; [1, 2, 3].NAME(0...-1)
  []=;; r = [1, 2, 3]; r[0] = 9; r;; r = [1, 2]; r[4] = 5; r;; r = [1, 2, 3]; r[0, 2] = [7]; r;; r = [1, 2, 3]; r[1..] = 8; r;; r = [1]; r[-1] = 2; r
  all?;; [1, 2].NAME { |x| x > 0 };; [1, 2].NAME { |x| x > 1 };; [].NAME;; [1, nil].NAME;; [1, 2].NAME(Integer)
  any? none? one?;; [1, 2].NAME { |x| x > 1 };; [1, 2].NAME { |x| x > 5 };; [].NAME;; [nil, 1].NAME;; [1, "a"].NAME(String)
  append push;; r = [1]; r.NAME(2);; r = [1]; r.NAME(2, 3);; r = []; r.NAME
  prepend unshift;; r = [1]; r.NAME(2);; r = [1]; r.NAME(2, 3);; r = []; r.NAME
  assoc;; [[1, 2], [3, 4]].NAME(3);; [["a", 1]].NAME("a");; [[1, 2]].NAME(9)
  rassoc;; [[1, 2], [3, 4]].NAME(4);; [["a", 1]].NAME(1);; [[1, 2]].NAME(9)
  at;; [1, 2, 3].at(0);; [1, 2, 3].at(-1);; [1].at(5)
  bsearch;; [1, 3, 5, 7].NAME { |x| x >= 4 };; [1, 3].NAME { |x| x >= 9 };; [1, 3, 5].NAME { |x| 3 <=> x }
  bsearch_index;; [1, 3, 5, 7].NAME { |x| x >= 4 };; [1, 3].NAME { |x| x >= 9 };; [1, 3, 5].NAME { |x| 3 <=> x }
  clear;; r = [1, 2]; r.NAME;; r = []; r.NAME;; r = [1]; r.NAME.size
  collect map;; [1, 2, 3].NAME { |x| x * 2 };; [].NAME { |x| x };; ["a", "b"].NAME(&:upcase);; [1, 2].NAME.with_index { |x, i| x * i }
  collect! map!;; r = [1, 2, 3]; r.NAME { |x| x * 2 };; r = []; r.NAME { |x| x };; r = ["a"]; r.NAME(&:upcase)
  combination;; [1, 2, 3].NAME(2).to_a;; [1, 2, 3].NAME(0).to_a;; [1, 2].NAME(3).to_a;; [1, 2, 3].NAME(2) { |x| y << x }
  permutation;; [1, 2, 3].NAME(2).to_a;; [1, 2].NAME.to_a;; [1, 2].NAME { |x| y << x }
  repeated_combination repeated_permutation;; [1, 2].NAME(2).to_a;; [1, 2].NAME(0).to_a;; [1, 2].NAME(1) { |x| y << x }
  compact;; [1, nil, 2].NAME;; [nil].NAME;; [false, nil].NAME
  compact!;; r = [1, nil, 2]; r.NAME;; r = [1]; r.NAME;; r = [nil]; r.NAME
  concat;; r = [1]; r.NAME([2, 3]);; r = [1]; r.NAME([2], [3]);; r = [1]; r.NAME
  count;; [1, 2, 2].count;; [1, 2, 2].count(2);; [1, 2, 3].count { |x| x > 1 };; [].count
  cycle;; [1, 2].cycle(2) { |x| y << x };; [1, 2].cycle(2).to_a;; [1, 2].cycle.first(5);; [].cycle { |x| y << x }
  deconstruct;; [1, 2].NAME;; [].NAME;; case [1, 2]; in [a, b]; a + b; end
  delete;; r = [1, 2, 1]; r.delete(1);; r = [1]; r.delete(9);; r = [1]; r.delete(9) { :none }
  delete_at;; r = [1, 2, 3]; r.delete_at(1);; r = [1, 2]; r.delete_at(-1);; r = [1]; r.delete_at(5)
  delete_if reject! select! filter! keep_if;; r = [1, 2, 3, 4]; r.NAME { |x| x > 2 };; r = [1]; r.NAME { |x| x > 2 };; r = [5]; r.NAME { |x| x > 2 };; r = []; r.NAME { true }
  reject select filter;; [1, 2, 3, 4].NAME { |x| x > 2 };; [1, 2, 3, 4].NAME(&:even?);; [].NAME { true };; [1, 2].NAME.to_a
  detect find;; [1, 2, 3].NAME { |x| x > 1 };; [1].NAME { |x| x > 1 };; [].NAME { true }
  rfind;; [1, 2, 3].NAME { |x| x > 1 };; [1].NAME { |x| x > 1 };; [3, 2, 1].NAME { |x| x > 1 }
  dig;; [[1, [2, 3]]].dig(0, 1, 0);; [1].dig(0);; [1].dig(5);; [{a: 1}].dig(0, :a)
  drop take;; [1, 2, 3].NAME(1);; [1, 2, 3].NAME(0);; [1, 2].NAME(5);; [1].NAME(-1)
  drop_while take_while;; [1, 2, 3, 1].NAME { |x| x < 3 };; [5].NAME { |x| x < 3 };; [].NAME { true }
  each;; [1, 2].each { |x| y << x };; [].each { |x| y << x };; [[1, 2]].each { |a, b| y << b };; [1, 2, 3].each { |x| break x if x > 1 }
  each_index;; ["a", "b"].NAME { |x| y << x };; [].NAME { |x| y << x };; ["a", "b"].NAME.to_a
  reverse_each;; [1, 2, 3].NAME { |x| y << x };; [].NAME { |x| y << x };; [1, 2].NAME.to_a
  empty?;; [].NAME;; [1].NAME;; [nil].NAME
  fetch;; [1, 2].fetch(0);; [1, 2].fetch(9);; [1, 2].fetch(9, 0);; [1, 2].fetch(9) { |i| i * 2 };; [1, 2].fetch(-1)
  fetch_values;; [1, 2, 3].NAME(0, 2);; [1].NAME(5);; [1].NAME(0, 5) { |i| i }
  fill;; r = [1, 2, 3]; r.NAME(0);; r = [1, 2, 3]; r.NAME(0, 1);; r = [1, 2, 3]; r.NAME(0, 1, 1);; r = [1, 2, 3]; r.NAME { |i| i * i };; r = [1, 2, 3]; r.NAME(9, 0..1)
  find_index index;; [1, 2, 3].NAME(2);; [1].NAME(9);; [1, 2, 3].NAME { |x| x > 1 };; [].NAME(1)
  rindex;; [1, 2, 1].NAME(1);; [1].NAME(9);; [1, 2, 3].NAME { |x| x < 3 }
  first last;; [1, 2].NAME(-1);; [1, 2, 3].NAME;; [1, 2, 3].NAME(2);; [].NAME;; [].NAME(1);; [1].NAME(5)
  flatten;; [1, [2, [3]]].NAME;; [1, [2, [3]]].NAME(1);; [].NAME;; [[], [1]].NAME
  flatten!;; r = [1, [2, [3]]]; r.NAME;; r = [1]; r.NAME;; r = [[1], [2]]; r.NAME(1)
  freeze;; [1].NAME;; [1].NAME.frozen?;; r = [1]; r.NAME; r << 2
  hash;; [1, 2].hash == [1, 2].hash;; [1].hash == [2].hash;; {[1, 2] => 3}[[1, 2]]
  include?;; [1, 2].NAME(2);; [1, 2].NAME(9);; ["a"].NAME("a");; [].NAME(nil)
  insert;; r = [1, 2]; r.NAME(1, 9);; r = [1, 2]; r.NAME(-1, 9);; r = [1]; r.NAME(3, 9);; r = [1, 2]; r.NAME(1, 8, 9)
  inspect to_s;; [1, "a", :b, nil, 2.5].NAME;; [].NAME;; [[1, 2], {a: 1}].NAME;; [true, 1..2].NAME
  join;; [1, 2, 3].join;; [1, 2, 3].join(", ");; [].join(",");; ["a", ["b", "c"]].join("-");; [1, nil, :a].join("|")
  length size;; [1, 2].NAME;; [].NAME;; [nil, [1, 2]].NAME
  max min;; [3, 1, 2].NAME;; [].NAME;; ["b", "a"].NAME;; [3, 1, 2].NAME(2);; ["aa", "b"].NAME { |a, b| a.size <=> b.size };; [1.5, 2].NAME
  minmax;; [3, 1, 2].NAME;; [].NAME;; ["b", "a"].NAME;; ["aa", "b"].NAME { |a, b| a.size <=> b.size }
  pack;; [65, 66].pack("C*");; ["abc"].pack("a5");; ["abc"].pack("m");; [1].pack("n");; [1, 2].pack("U*");; ["616263"].pack("H*");; [1].pack("N");; [1.5].pack("E")
  pop;; r = [1, 2, 3]; r.NAME;; r = []; r.NAME;; r = [1, 2, 3]; r.NAME(2)
  shift;; r = [1, 2, 3]; r.NAME;; r = []; r.NAME;; r = [1, 2, 3]; r.NAME(2)
  product;; [1, 2].NAME([3, 4]);; [1, 2].NAME;; [1].NAME([]);; [1, 2].NAME([3], [4, 5])
  replace;; r = [1, 2]; r.NAME([3]);; r = [1]; r.NAME([]);; r = []; r.NAME([1, 2])
  reverse;; [1, 2, 3].NAME;; [].NAME;; ["a", nil].NAME
  reverse!;; r = [1, 2, 3]; r.NAME;; r = []; r.NAME;; r = [1, 2]; r.NAME
  rotate;; [1, 2, 3].NAME;; [1, 2, 3].NAME(-1);; [1, 2, 3].NAME(2);; [].NAME
  rotate!;; r = [1, 2, 3]; r.NAME;; r = [1, 2, 3]; r.NAME(-1);; r = []; r.NAME
  sample;; [1].NAME;; [].NAME;; [1, 2, 3].include?([1, 2, 3].NAME);; [1, 2, 3].NAME(2).size;; [1, 2, 3].NAME(random: Random.new(1))
  shuffle;; [1, 2, 3].NAME.sort;; [].NAME;; [1].NAME;; [1, 2, 3, 4].NAME(random: Random.new(1))
  shuffle!;; r = [1]; r.NAME;; r = []; r.NAME;; r = [1, 2, 3, 4]; r.NAME(random: Random.new(1))
  slice!;; r = [1, 2, 3]; r.NAME(0);; r = [1, 2, 3]; r.NAME(1, 2);; r = [1, 2, 3]; r.NAME(0..1);; r = [1]; r.NAME(9)
  sort;; [3, 1, 2].NAME;; ["b", "a"].NAME;; [].NAME;; [3, 1, 2].NAME { |a, b| b <=> a };; [2.5, 1].NAME;; [[2, 1], [1, 9]].NAME
  sort!;; r = [3, 1, 2]; r.NAME;; r = ["b", "a"]; r.NAME;; r = [3, 1, 2]; r.NAME { |a, b| b <=> a }
  sort_by!;; r = [3, 1, 2]; r.NAME { |x| -x };; r = ["bb", "a"]; r.NAME(&:size);; r = []; r.NAME { |x| x }
  sum;; [1, 2, 3].sum;; [].sum;; [1.5, 2].sum;; [1, 2].sum(10);; [1, 2].sum { |x| x * 2 };; ["a", "b"].sum("")
  to_a to_ary;; [1, 2].NAME;; [].NAME;; r = [1]; r.NAME.equal?(r)
  to_h;; [[1, 2], [3, 4]].NAME;; [].NAME;; [1, 2].NAME { |x| [x, x * 2] };; [1].NAME
  transpose;; [[1, 2], [3, 4]].NAME;; [].NAME;; [[1, 2, 3]].NAME;; [[1], [2, 3]].NAME
  uniq;; [1, 1, 2].NAME;; [].NAME;; [1, 2, 3, 4].NAME { |x| x.even? };; ["a", "a"].NAME
  uniq!;; r = [1, 1, 2]; r.NAME;; r = [1]; r.NAME;; r = [1, 2, 3]; r.NAME { |x| x.odd? }
  values_at;; [1, 2, 3].NAME(0, 2);; [1].NAME(5);; [1, 2, 3].NAME(0..1);; [1].NAME
  zip;; [1, 2].NAME([3, 4]);; [1, 2].NAME([3]);; [1, 2].NAME([3, 4], [5, 6]);; [1].NAME;; [1, 2].NAME([3, 4]) { |x| y << x }
  initialize;; Array.new(2);; Array.new(2, 1);; Array.new(2) { |i| i };; r = [1]; r.send(:initialize, 2)
  initialize_copy;; r = [1, 2]; d = r.dup; d << 3; [r, d];; r = [1]; r.clone;; r = [1]; r.send(:initialize_copy, [2, 3])
C

ClassSpec.find('Range').usual <<~'C'
  %;; ((1..10) % 3).to_a;; (1..10) % 3;; ((0..5) % 2).to_a
  step;; (1..10).step(3).to_a;; (1..5).step(2) { |x| y << x };; (1.0..2.0).step(0.5).to_a;; (1..10).step(3);; ("a".."e").step(2).to_a
  ==;; (1..3) == (1..3);; (1..3) == (1...3);; (1..3) == 1;; (1..3) == (1..4)
  eql?;; (1..3).eql?(1..3);; (1..3).eql?(1...3);; (1..3).eql?(1.0..3.0)
  === cover? include? member?;; (1..5).NAME(3);; (1..5).NAME(9);; (1...5).NAME(5);; (1..5).NAME(2.5);; ("a".."e").NAME("c");; (1..).NAME(100)
  begin end;; (1..3).NAME;; (1..).NAME;; (..3).NAME;; ("a".."c").NAME
  bsearch;; (0..100).bsearch { |x| x >= 42 };; (0..10).bsearch { |x| x > 50 };; (0..100).bsearch { |x| 42 <=> x }
  clamp;; (1..10).clamp(3, 5);; (1..4).clamp(0..9);; (1..10).clamp(3..5)
  count;; (1..5).count;; (1...5).count;; (1..5).count(&:even?);; (1..5).count(3)
  each;; (1..3).each { |x| y << x };; (1...3).each { |x| y << x };; ("a".."c").each { |x| y << x };; (3..1).each { |x| y << x };; (1..3).each.to_a
  reverse_each;; (1..3).reverse_each { |x| y << x };; (1..3).reverse_each.to_a;; (3..1).reverse_each { |x| y << x }
  to_a entries;; (1..3).NAME;; (1...3).NAME;; ("a".."e").NAME;; (3..1).NAME;; (1..).NAME
  exclude_end?;; (1..3).NAME;; (1...3).NAME;; (1..).NAME
  first;; (1..3).first;; (1..5).first(2);; ("a".."c").first;; (1..2).first(9)
  last;; (1..3).last;; (1...3).last;; (1..5).last(2);; ("a".."c").last
  hash;; (1..3).hash == (1..3).hash;; (1..3).hash == (1..4).hash;; {(1..3) => 1}[1..3]
  inspect to_s;; (1..3).NAME;; (1...3).NAME;; ("a".."c").NAME;; (1..).NAME;; (..5).NAME
  max min;; (1..5).NAME;; (1...5).NAME;; (5..1).NAME;; ("a".."c").NAME;; (1..5).NAME(2);; (1.0..2.5).NAME
  minmax;; (1..5).NAME;; (1...5).NAME;; (5..1).NAME;; ("a".."c").NAME
  overlap?;; (1..3).NAME(2..5);; (1..3).NAME(4..5);; (1...3).NAME(3..5)
  size;; (1..5).size;; (1...5).size;; (5..1).size;; (1..).size
  to_set;; (1..3).to_set;; (1...3).to_set;; (3..1).to_set
  initialize;; Range.new(1, 3);; Range.new(1, 3, true);; Range.new("a", "c").to_a
  initialize_copy;; (1..3).dup;; (1..3).clone;; (1..3).dup == (1..3)
C

ClassSpec.find('Enumerable').usual <<~'C'
  all? any? none? one?;; Each.new(1, 2, 3).NAME { |x| x > 2 };; Each.new(1, 2).NAME { |x| x > 0 };; Each.new.NAME;; Each.new(nil, 1).NAME;; Each.new(1, 2).NAME(Integer)
  chain;; Each.new(1, 2).NAME([3]).to_a;; Each.new(1).NAME.to_a;; (1..2).NAME([5]).size
  chunk;; Each.new(1, 1, 2, 3).NAME { |x| x.odd? }.to_a;; Each.new(1).NAME { |x| x }.to_a;; Each.new.NAME { |x| x }.to_a
  chunk_while slice_when;; Each.new(1, 2, 4, 5).NAME { |a, b| b == a + 1 }.to_a;; Each.new(1).NAME { |a, b| true }.to_a;; [1, 2, 4].NAME { |a, b| b == a + 1 }.to_a
  collect map;; Each.new(1, 2, 3).NAME { |x| x * 2 };; Each.new.NAME { |x| x };; Each.new("a").NAME(&:upcase);; Each.new(1, 2).NAME.to_a
  collect_concat flat_map;; Each.new(1, 2).NAME { |x| [x, x * 2] };; Each.new(1, 2).NAME { |x| x };; Each.new([1, 2], [3]).NAME { |x| x }
  compact;; Each.new(1, nil, 2).NAME;; Each.new.NAME;; Each.new(false, nil).NAME
  count;; Each.new(1, 2, 2).count;; Each.new(1, 2, 2).count(2);; Each.new(1, 2, 3).count { |x| x > 1 }
  cycle;; Each.new(1, 2).cycle(2) { |x| y << x };; Each.new(1, 2).cycle.first(5);; Each.new(1, 2).cycle(2).to_a
  detect find;; Each.new(1, 2, 3).NAME { |x| x > 1 };; Each.new(1).NAME { |x| x > 1 };; Each.new.NAME { true }
  drop take;; Each.new(1, 2, 3).NAME(1);; Each.new(1, 2).NAME(0);; Each.new(1).NAME(5);; Each.new(1).NAME(-1)
  drop_while take_while;; Each.new(1, 2, 3, 1).NAME { |x| x < 3 };; Each.new(5).NAME { |x| x < 3 };; Each.new.NAME { true }
  each_cons each_slice;; Each.new(1, 2, 3).NAME(2) { |x| y << x };; Each.new(1, 2, 3).NAME(2).to_a;; Each.new(1).NAME(2).to_a;; Each.new(1).NAME(0)
  each_entry;; Each.new(1, 2).NAME { |x| y << x };; Each.new(1, 2).NAME.to_a;; Each2.new(5).NAME { |x| y << x }
  each_with_index;; Each.new("a", "b").NAME { |x, i| y << [x, i] };; Each.new("a", "b").NAME.to_a;; Each.new("a").NAME.map { |x, i| x * (i + 1) }
  reverse_each;; Each.new(1, 2, 3).NAME { |x| y << x };; Each.new(1, 2).NAME.to_a;; Each.new.NAME { |x| y << x }
  each_with_object;; Each.new(1, 2).NAME([]) { |x, a| a << x * 2 };; Each.new(1, 2).NAME({}) { |x, h| h[x] = 1 };; Each.new.NAME([]) { }
  entries to_a;; Each.new(1, 2).NAME;; Each.new.NAME;; Each2.new(5, 6).NAME
  filter find_all select reject;; Each.new(1, 2, 3).NAME { |x| x > 1 };; Each.new(1, 2, 3, 4).NAME(&:even?);; Each.new.NAME { true };; Each.new(1, 2).NAME.to_a
  filter_map;; Each.new(1, 2, 3).NAME { |x| x * 2 if x > 1 };; Each.new(1).NAME { nil };; Each.new.NAME { |x| x }
  find_index;; Each.new(1, 2, 3).NAME(2);; Each.new(1).NAME(9);; Each.new(1, 2, 3).NAME { |x| x > 1 }
  first;; Each.new(1, 2, 3).first;; Each.new(1, 2, 3).first(2);; Each.new.first;; Each.new(1).first(5)
  grep;; Each.new(1, "a", 2).grep(Integer);; Each.new("ab", "c").grep(/a/);; Each.new(1, 5).grep(1..3);; Each.new("a", "b").grep(/a/) { |x| x.upcase }
  grep_v;; Each.new(1, "a", 2).grep_v(Integer);; Each.new("ab", "c").grep_v(/a/);; Each.new(1, 5).grep_v(1..3) { |x| x * 2 }
  group_by;; Each.new(1, 2, 3).NAME { |x| x.odd? };; Each.new("a", "bb", "c").NAME(&:size);; Each.new.NAME { |x| x }
  include? member?;; Each.new(1, 2).NAME(2);; Each.new(1, 2).NAME(9);; Each.new("a").NAME("a")
  inject reduce;; Each.new(1, 2, 3).NAME(:+);; Each.new(1, 2, 3).NAME { |a, b| a * b };; Each.new(1, 2).NAME(10) { |a, b| a + b };; Each.new.NAME(:+);; Each.new(1, 2).NAME(5, :+)
  lazy;; Each.new(1, 2).lazy;; Each.new(1, 2).lazy.class;; [1].lazy.class
  max min;; Each.new(3, 1, 2).NAME;; Each.new.NAME;; Each.new("b", "a").NAME;; Each.new(3, 1, 2).NAME(2);; Each.new("aa", "b").NAME { |a, b| a.size <=> b.size }
  max_by min_by;; Each.new("aa", "b", "ccc").NAME(&:size);; Each.new.NAME { |x| x };; Each.new(1, 2, 3).NAME { |x| -x };; Each.new("aa", "b", "ccc").NAME(2, &:size)
  minmax;; Each.new(3, 1, 2).NAME;; Each.new.NAME;; Each.new("aa", "b").NAME { |a, b| a.size <=> b.size }
  minmax_by;; Each.new("aa", "b", "ccc").NAME(&:size);; Each.new.NAME { |x| x };; Each.new(1, 2, 3).NAME { |x| -x }
  partition;; Each.new(1, 2, 3).NAME { |x| x > 1 };; Each.new.NAME { true };; Each.new(1, 2, 3, 4).NAME(&:even?)
  slice_before slice_after;; Each.new(1, 2, 3, 4).NAME { |x| x.even? }.to_a;; Each.new("a", "b", "a").NAME("a").to_a;; Each.new(1).NAME { true }.to_a
  sort;; Each.new(3, 1, 2).NAME;; Each.new("b", "a").NAME;; Each.new(3, 1, 2).NAME { |a, b| b <=> a };; Each.new.NAME
  sort_by;; Each.new(3, 1, 2).NAME { |x| -x };; Each.new("ccc", "a", "bb").NAME(&:size);; Each.new.NAME { |x| x }
  sum;; Each.new(1, 2, 3).sum;; Each.new.sum;; Each.new(1.5, 2).sum;; Each.new(1, 2).sum(10);; Each.new(1, 2).sum { |x| x * 2 }
  tally;; Each.new("a", "b", "a").NAME;; Each.new.NAME;; Each.new(1, 1).NAME
  to_h;; Each.new([1, 2], [3, 4]).NAME;; Each.new(1, 2).NAME { |x| [x, x * 2] };; Each.new.NAME
  to_set;; Each.new(1, 1, 2).NAME;; Each.new.NAME;; Each.new("a").NAME.class
  uniq;; Each.new(1, 1, 2).NAME;; Each.new(1, 2, 3).NAME { |x| x.odd? };; Each.new.NAME
  zip;; Each.new(1, 2).NAME([3, 4]);; Each.new(1, 2).NAME([3]);; Each.new(1, 2).NAME([3, 4], [5, 6]);; Each.new(1, 2).NAME([3, 4]) { |x| y << x }
C
