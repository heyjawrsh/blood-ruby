ClassSpec.find('Set').usual <<~'C'
  .[];; Set[1, 2, 2];; Set[];; Set["a", :b, nil]
  & intersection;; Set[1, 2, 3].NAME(Set[2, 3, 4]);; Set[1].NAME([2]);; Set[1, 2].NAME([2])
  | + union;; Set[1, 2].NAME(Set[2, 3]);; Set[1].NAME([5]);; Set[].NAME(Set[])
  - difference;; Set[1, 2, 3].NAME(Set[2]);; Set[1].NAME([1]);; Set[1, 2].NAME([9])
  ^;; Set[1, 2] ^ Set[2, 3];; Set[1] ^ Set[1];; Set[1] ^ [2]
  < proper_subset? <= subset?;; Set[1].NAME(Set[1, 2]);; Set[1, 2].NAME(Set[1]);; Set[1, 2].NAME(Set[1, 2]);; Set[].NAME(Set[1])
  > proper_superset? >= superset?;; Set[1].NAME(Set[1, 2]);; Set[1, 2].NAME(Set[1]);; Set[1, 2].NAME(Set[1, 2]);; Set[1].NAME(Set[])
  <=>;; Set[1] <=> Set[1, 2];; Set[1, 2] <=> Set[1];; Set[1] <=> Set[1];; Set[1] <=> Set[2]
  == eql?;; Set[1, 2].NAME(Set[2, 1]);; Set[1].NAME(Set[2]);; Set[].NAME(Set[]);; Set[1].NAME([1])
  === include? member?;; Set[1, 2].NAME(1);; Set[1, 2].NAME(9);; Set["a"].NAME("a");; Set[nil].NAME(nil)
  << add;; r = Set[1]; r.NAME(2);; r = Set[1]; r.NAME(1);; r = Set[]; r.NAME("a")
  add?;; r = Set[1]; r.NAME(2);; r = Set[1]; r.NAME(1);; r = Set[]; r.NAME(nil)
  delete delete?;; r = Set[1, 2]; r.NAME(1);; r = Set[1]; r.NAME(9);; r = Set["a"]; r.NAME("a")
  classify;; Set[1, 2, 3].NAME { |x| x.odd? };; Set["a", "bb"].NAME(&:size);; Set[].NAME { |x| x }
  clear reset;; r = Set[1, 2]; r.NAME;; r = Set[]; r.NAME;; r = Set["a"]; r.NAME.size
  collect! map!;; r = Set[1, 2, 3]; r.NAME { |x| x * 2 };; r = Set[1, 2]; r.NAME { 0 };; r = Set[]; r.NAME { |x| x }
  compare_by_identity;; r = Set[]; r.NAME;; r = Set[1]; r.NAME.include?(1);; r = Set[1]; r.NAME.compare_by_identity?
  compare_by_identity?;; Set[1].NAME;; Set[].NAME;; Set[].compare_by_identity.NAME
  delete_if reject! select! filter! keep_if;; r = Set[1, 2, 3, 4]; r.NAME { |x| x > 2 };; r = Set[1]; r.NAME { |x| x > 2 };; r = Set[5]; r.NAME { |x| x > 2 };; r = Set[]; r.NAME { true }
  disjoint? intersect?;; Set[1, 2].NAME(Set[2, 3]);; Set[1].NAME(Set[2]);; Set[1].NAME([1])
  divide;; Set[1, 2, 3].NAME { |x| x % 2 };; Set["a", "bb", "c"].NAME(&:size);; Set[1, 2, 5].NAME { |a, b| (a - b).abs == 1 }
  each;; Set[1, 2].each { |x| y << x };; Set[].each { |x| y << x };; Set[1, 2].each.to_a;; Set[3, 1].map { |x| x * 2 }
  empty?;; Set[].NAME;; Set[1].NAME;; Set[nil].NAME
  flatten flatten!;; r = Set[1, Set[2, Set[3]]]; r.NAME;; r = Set[1]; r.NAME;; r = Set[Set[1], Set[1]]; r.NAME
  hash;; Set[1, 2].hash == Set[2, 1].hash;; Set[1].hash == Set[2].hash;; {Set[1] => 2}[Set[1]]
  inspect to_s;; Set[1, 2].NAME;; Set[].NAME;; Set["a", :b, nil].NAME
  join;; Set[1, 2].join;; Set[1, 2].join(", ");; Set[].join("-")
  length size;; Set[1, 2].NAME;; Set[].NAME;; Set[1, 1].NAME
  merge;; r = Set[1]; r.NAME([2, 3]);; r = Set[1]; r.NAME(Set[1, 2]);; r = Set[1]; r.NAME([2], [3]);; r = Set[1]; r.NAME(2..4)
  subtract;; r = Set[1, 2, 3]; r.NAME([2]);; r = Set[1]; r.NAME(Set[1]);; r = Set[1]; r.NAME([])
  replace;; r = Set[1]; r.NAME([2, 3]);; r = Set[1]; r.NAME(Set[]);; r = Set[]; r.NAME(Set[1])
  to_a;; Set[3, 1, 2].NAME;; Set[].NAME;; Set[1, 1].NAME
  to_set;; Set[1].to_set;; r = Set[1]; r.to_set.equal?(r);; [1, 1].to_set
  initialize;; Set.new([1, 2, 2]);; Set.new;; Set.new([1, 2]) { |x| x * 10 };; Set.new(1..3);; Set.new(5)
  initialize_copy;; r = Set[1]; d = r.dup; d << 2; [r, d];; r = Set[1]; r.clone;; r = Set[]; r.send(:initialize_copy, Set[1])
C

ClassSpec.find('Struct').usual <<~'C'
  .new;; Struct.new(:a, :b).new(1, 2).a;; Struct.new(:a).members;; Struct.new(:a, keyword_init: true).new(a: 1).a;; Struct.new(:a) { def hi; "hi #{a}"; end }.new("x").hi
  == eql?;; Point.new(1, 2).NAME(Point.new(1, 2));; Point.new(1, 2).NAME(Point.new(1, 3));; Point.new(1, 2).NAME(5)
  [];; Point.new(1, 2)[0];; Point.new(1, 2)[:y];; Point.new(1, 2)["x"];; Point.new(1, 2)[-1];; Point.new(1, 2)[5];; Point.new(1, 2)[:z]
  []=;; r = Point.new(1, 2); r[0] = 9; r;; r = Point.new(1, 2); r[:y] = 9; r;; r = Point.new(1, 2); r["x"] = 9; r;; r = Point.new(1, 2); r[:z] = 9
  deconstruct to_a values;; Point.new(1, 2).NAME;; Point.new.NAME;; Point.new([1], "a").NAME
  deconstruct_keys;; Point.new(1, 2).NAME([:x]);; Point.new(1, 2).NAME(nil);; case Point.new(1, 2); in {x:}; x; end
  dig;; Point.new([1, 2], 3).dig(:x, 0);; Point.new(1, 2).dig(:y);; Point.new({a: 5}, 2).dig(0, :a)
  each;; Point.new(1, 2).each { |x| y << x };; Point.new(1, 2).each.to_a;; Point.new(1, 2).map { |x| x * 2 }
  each_pair;; Point.new(1, 2).each_pair { |k, v| y << [k, v] };; Point.new(1, 2).each_pair.to_a;; Kw.new(a: 1).each_pair { |k, v| y << k }
  filter select;; Point.new(1, 2).NAME { |x| x > 1 };; Point.new(1, 2).NAME(&:even?);; Point.new(1, 2).NAME { false }
  hash;; Point.new(1, 2).hash == Point.new(1, 2).hash;; Point.new(1, 2).hash == Point.new(2, 1).hash;; {Point.new(1, 2) => 1}[Point.new(1, 2)]
  inspect to_s;; Point.new(1, 2).NAME;; Point.new("a", nil).NAME;; Kw.new(a: 1, b: 2).NAME
  length size;; Point.new(1, 2).NAME;; One.new(1).NAME;; Point.new.NAME
  members;; Point.new(1, 2).NAME;; Kw.new(a: 1).NAME;; One.new(1).NAME
  to_h;; Point.new(1, 2).to_h;; Point.new(1, 2).to_h { |k, v| [k.to_s, v * 2] };; Kw.new(a: 1).to_h
  values_at;; Point.new(1, 2).NAME(0);; Point.new(1, 2).NAME(1, 0);; Point.new(1, 2).NAME(0..1);; Point.new(1, 2).NAME(5)
  initialize;; Point.new(1, 2);; Point.new(1);; Point.new(1, 2, 3);; Kw.new(a: 1, b: 2);; Kw.new(1)
  initialize_copy;; r = Point.new(1, 2); d = r.dup; d.x = 5; [r, d];; r = Point.new(1, 2); r.clone;; r = Point.new(1, 2); r.send(:initialize_copy, Point.new(3, 4))
C

ClassSpec.find('Data').usual <<~'C'
  .define;; Data.define(:a, :b).new(1, 2).a;; Data.define(:a).members;; Data.define(:a).new(a: 3).a;; Data.define(:a) { def hi; "hi #{a}"; end }.new("x").hi
  == eql?;; Coord.new(1, 2).NAME(Coord.new(1, 2));; Coord.new(1, 2).NAME(Coord.new(1, 3));; Coord.new(1, 2).NAME(5)
  deconstruct;; Coord.new(1, 2).NAME;; Wrap.new("a").NAME;; case Coord.new(1, 2); in [a, b]; a + b; end
  deconstruct_keys;; Coord.new(1, 2).NAME([:x]);; Coord.new(1, 2).NAME(nil);; case Coord.new(1, 2); in {x:}; x; end
  hash;; Coord.new(1, 2).hash == Coord.new(1, 2).hash;; Coord.new(1, 2).hash == Coord.new(2, 1).hash;; {Coord.new(1, 2) => 1}[Coord.new(1, 2)]
  inspect to_s;; Coord.new(1, 2).NAME;; Coord.new("a", nil).NAME;; Wrap.new([1]).NAME
  members;; Coord.new(1, 2).NAME;; Wrap.new(1).NAME;; Empty.new.NAME
  to_h;; Coord.new(1, 2).to_h;; Coord.new(1, 2).to_h { |k, v| [k.to_s, v * 2] };; Empty.new.to_h
  with;; Coord.new(1, 2).with(x: 5);; Coord.new(1, 2).with;; Coord.new(1, 2).with(x: 3, y: 4);; Coord.new(1, 2).with(z: 1)
  initialize;; Coord.new(1, 2);; Coord.new(x: 1, y: 2);; Coord.new(1);; Coord.new(1, 2, 3)
  initialize_copy;; Coord.new(1, 2).dup;; Coord.new(1, 2).clone;; Coord.new(1, 2).dup == Coord.new(1, 2)
C

ClassSpec.find('Symbol').usual <<~'C'
  <=>;; :a <=> :b;; :b <=> :a;; :a <=> :a;; :a <=> "a"
  == ===;; :a.NAME(:a);; :a.NAME(:b);; :a.NAME("a")
  =~;; :hello =~ /ll/;; :hello =~ /z/;; :a1 =~ /\d/
  [] slice;; :hello.NAME(0);; :hello.NAME(1, 2);; :hello.NAME(1..2);; :hello.NAME("ell");; :hello.NAME(9);; :hello.NAME(/l+/)
  capitalize downcase swapcase upcase;; :hello.NAME;; :Hello.NAME;; :ABC.NAME;; :a1.NAME
  casecmp casecmp?;; :a.NAME(:A);; :a.NAME(:b);; :b.NAME(:a);; :a.NAME("a")
  empty?;; :a.NAME;; :"".NAME;; :" ".NAME
  encoding;; :a.NAME;; :"\u00e9".NAME;; :foo.NAME.name
  end_with?;; :hello.NAME("lo");; :hello.NAME("he");; :hello.NAME("x", "o")
  start_with?;; :hello.NAME("he");; :hello.NAME("lo");; :hello.NAME("x", "h")
  id2name to_s name;; :a.NAME;; :"a b".NAME;; :foo=.NAME;; :hello.NAME.class
  inspect;; :a.inspect;; :"a b".inspect;; :foo=.inspect;; :"1a".inspect;; :+.inspect;; :a?.inspect
  intern to_sym;; :a.NAME;; :"a b".NAME;; :a.NAME.equal?(:a)
  length size;; :a.NAME;; :hello.NAME;; :"".NAME;; :"\u00e9".NAME
  match;; :hello.match(/l(l)/);; :hello.match(/z/);; :hello.match("ll")[0]
  match?;; :hello.match?(/ll/);; :hello.match?(/z/);; :hello.match?("h")
  next succ;; :a.NAME;; :az.NAME;; :a9.NAME;; :zz.NAME
  to_proc;; ["a", "b"].map(&:upcase);; :upcase.to_proc.call("a");; :+.to_proc.call(1, 2);; [1, 2, 3].select(&:odd?)
C

ClassSpec.find('Time').usual <<~'C'
  .at;; Time.at(0).utc;; Time.at(1700000000).utc;; Time.at(1.5).utc.subsec;; Time.at(0, in: "+09:00");; Time.at(0, 500, :millisecond).utc.usec;; Time.at(0)
  .utc .gm;; Time.NAME(2024, 2, 29);; Time.NAME(2024);; Time.NAME(2024, 12, 25, 10, 30, 15);; Time.NAME(2024, "jan", 1);; Time.NAME(2024, 13, 1)
  .local .mktime;; Time.NAME(2024, 2, 29);; Time.NAME(2024);; Time.NAME(2024, 7, 4, 10, 30, 15);; Time.NAME(2024, 13, 1)
  +;; Time.utc(2024, 1, 1) + 60;; Time.utc(2024, 2, 28) + 86400;; Time.utc(2024, 1, 1) + 0.5;; Time.utc(2024, 1, 1) + -1;; Time.utc(2024) + "a"
  -;; Time.utc(2024, 1, 2) - Time.utc(2024, 1, 1);; Time.utc(2024, 1, 1) - 60;; Time.utc(2024, 3, 1) - 86400;; Time.utc(2024) - "a"
  <=>;; Time.utc(2024) <=> Time.utc(2025);; Time.utc(2025) <=> Time.utc(2024);; Time.utc(2024) <=> Time.utc(2024);; Time.utc(2024) <=> 5
  eql?;; Time.utc(2024).eql?(Time.utc(2024));; Time.utc(2024).eql?(Time.utc(2025));; Time.utc(2024).eql?(1)
  asctime ctime inspect to_s;; Time.utc(2024, 2, 29, 1, 2, 3).NAME;; Time.local(2024, 7, 4, 12).NAME;; Time.new(2024, 1, 2, 3, 4, 5, "+09:00").NAME
  year month mon day mday hour min sec wday yday zone;; Time.utc(2024, 2, 29, 13, 45, 59).NAME;; Time.utc(1999, 12, 31, 23, 0, 0).NAME;; Time.local(2024, 7, 4, 6, 7, 8).NAME
  nsec tv_nsec usec tv_usec subsec;; Time.at(1.5).NAME;; Time.at(0).NAME;; Time.at(1, 123456).NAME
  ceil floor round;; Time.at(1.25r).utc.NAME;; Time.at(1.75r).utc.NAME(1);; Time.at(5).utc.NAME
  deconstruct_keys;; Time.utc(2024, 5, 6).NAME([:year, :month]);; case Time.utc(2024, 5, 6); in {year:, day:}; [year, day]; end;; Time.utc(2024, 5, 6).NAME(nil)
  dst? isdst;; Time.local(2024, 7, 1).NAME;; Time.local(2024, 1, 1).NAME;; Time.utc(2024, 7, 1).NAME
  gmt? utc?;; Time.utc(2024).NAME;; Time.local(2024).NAME;; Time.local(2024).utc.NAME
  gmt_offset gmtoff utc_offset;; Time.utc(2024).NAME;; Time.local(2024, 7, 1).NAME;; Time.local(2024, 1, 1).NAME;; Time.new(2024, 1, 1, 0, 0, 0, "+09:00").NAME
  getgm getutc gmtime utc;; r = Time.local(2024, 7, 1, 12); r.NAME;; r = Time.utc(2024); r.NAME;; r = Time.new(2024, 1, 1, 0, 0, 0, "+09:00"); r.NAME
  getlocal localtime;; r = Time.utc(2024, 7, 1); r.NAME;; r = Time.utc(2024, 7, 1); r.NAME("+09:00");; r = Time.utc(2024, 1, 1); r.NAME(3600)
  hash;; Time.utc(2024).hash == Time.utc(2024).hash;; Time.utc(2024).hash == Time.utc(2025).hash;; {Time.utc(2024) => 1}[Time.utc(2024)]
  sunday? monday? tuesday? wednesday? thursday? friday? saturday?;; Time.utc(2024, 1, 1).NAME;; Time.utc(2024, 1, 6).NAME;; Time.utc(2024, 1, 7).NAME;; Time.utc(2024, 1, 3).NAME
  iso8601 xmlschema;; Time.utc(2024, 1, 2, 3, 4, 5).NAME;; Time.new(2024, 1, 2, 3, 4, 5, "+09:00").NAME;; Time.at(1.5r).utc.NAME(3)
  strftime;; Time.utc(2024, 1, 2, 3, 4, 5).NAME("%Y-%m-%d");; Time.utc(2024, 1, 2, 15, 4, 5).NAME("%H:%M:%S %p %I");; Time.utc(2024, 1, 2).NAME("%A, %B %-d, %Y");; Time.utc(2024, 1, 2).NAME("%a %b %e %j");; Time.utc(2024, 1, 2).NAME("%s %z %Z %%");; Time.utc(2024, 1, 2).NAME("%F %T %y")
  to_a to_f to_i tv_sec to_r;; Time.utc(2024, 1, 2, 3, 4, 5).NAME;; Time.at(0).NAME;; Time.at(1.5).NAME
  initialize;; Time.new(2024, 2, 29);; Time.new(2024, 2, 29, 12, 30, 45);; Time.new(2024, 1, 1, 0, 0, 0, "+09:00");; Time.new("2024-01-02 03:04:05 UTC");; Time.new(2024, 1, 1, in: "UTC");; Time.new(2024, 13, 1)
  initialize_copy;; Time.utc(2024).dup;; Time.utc(2024).clone;; Time.utc(2024).dup == Time.utc(2024)
  _dump;; Time.utc(2024, 1, 2).send(:_dump);; Time.utc(2024, 1, 2, 3, 4, 5).send(:_dump).size
C

ClassSpec.find('Regexp').usual <<~'C'
  .new .compile;; Regexp.NAME("a+");; Regexp.NAME("a+").match?("caat");; Regexp.NAME("a", Regexp::IGNORECASE);; Regexp.NAME(/a/i);; Regexp.NAME("a", "i");; Regexp.NAME("(")
  .escape .quote;; Regexp.NAME("a.b*c");; Regexp.NAME("abc");; Regexp.NAME("a b\n");; Regexp.NAME("[x]")
  .last_match;; "hello" =~ /l(l)/; Regexp.last_match(1);; "hello" =~ /l(l)/; Regexp.last_match[0];; "hello" =~ /z/; Regexp.last_match
  .linear_time?;; Regexp.linear_time?(/a+/);; Regexp.linear_time?(/ab/)
  .try_convert;; Regexp.try_convert(/a/);; Regexp.try_convert("a");; Regexp.try_convert(nil)
  .union;; Regexp.union("a", "b");; Regexp.union(/a/, /b/);; Regexp.union(["a.c", "b"]);; Regexp.union
  == eql?;; /a/.NAME(/a/);; /a/.NAME(/b/);; /a/.NAME(/a/i);; /a/.NAME("a")
  ===;; /a/ === "cat";; /a/ === "dog";; /a/ === nil;; /a/ === :cat
  =~;; /a/ =~ "cat";; /a/ =~ "dog";; /(\d+)/ =~ "ab12"; $1;; /a/ =~ nil
  casefold?;; /a/.NAME;; /a/i.NAME;; /a/m.NAME
  encoding fixed_encoding?;; /a/.NAME;; /\u00e9/.NAME;; /a/u.NAME
  hash;; /a/.hash == /a/.hash;; /a/.hash == /b/.hash;; {/a/ => 1}[/a/]
  inspect to_s source;; /a+/.NAME;; /a/i.NAME;; /a\/b/.NAME;; /(?<x>\d)/mix.NAME
  match;; /l(l)/.match("hello");; /z/.match("hello");; /(\w)(\d)/.match("a1").captures;; /l/.match("hello", 3).begin(0);; /a/.match(nil)
  match?;; /a/.match?("cat");; /a/.match?("dog");; /a/.match?(nil);; /a/.match?("cat", 2)
  named_captures names;; /(?<a>.)(?<b>.)/.NAME;; /(.)/.NAME;; /a/.NAME
  options;; /a/.NAME;; /a/i.NAME;; /a/mix.NAME
  timeout;; /a/.timeout;; Regexp.new("a", timeout: 2).timeout
  ~;; $_ = "cat"; ~/a/;; $_ = "dog"; ~/a/
  initialize;; Regexp.new("ab");; Regexp.new("ab", true);; Regexp.new("ab").source
  initialize_copy;; /a/.dup;; /a/.clone;; /a/i.dup == /a/i
C

ClassSpec.find('MatchData').usual <<~'C'
  == eql?;; /l/.match("hello").NAME(/l/.match("hello"));; /l/.match("hello").NAME(/e/.match("hello"));; /l/.match("hello").NAME(1)
  [];; /(l)(o)/.match("hello")[0];; /(l)(o)/.match("hello")[1];; /(l)(o)/.match("hello")[5];; /(?<a>l)/.match("hello")[:a];; /(?<a>l)/.match("hello")["a"];; /(l)(o)/.match("hello")[1, 2]
  begin end offset bytebegin byteend byteoffset;; /l(l)/.match("hello").NAME(0);; /l(l)/.match("hello").NAME(1);; /(?<a>l)/.match("hello").NAME(:a);; /(z)?l/.match("hello").NAME(1)
  match match_length;; /l(l)/.match("hello").NAME(0);; /l(l)/.match("hello").NAME(1);; /(?<a>l)/.match("hello").NAME(:a);; /(z)?l/.match("hello").NAME(1)
  integer_at;; /(\d+)-(\d+)/.match("12-34").NAME(1);; /(\d+)-(\d+)/.match("12-34").NAME(2);; /(?<n>\d+)/.match("a12").NAME(:n);; /(\d)?a/.match("a").NAME(1)
  captures deconstruct;; /(l)(o)/.match("hello").NAME;; /l/.match("hello").NAME;; /(z)?l/.match("hello").NAME
  deconstruct_keys;; /(?<a>l)(?<b>o)/.match("hello").NAME([:a]);; /(?<a>l)/.match("hello").NAME(nil);; case /(?<a>l)/.match("hello"); in {a:}; a; end
  named_captures;; /(?<a>l)(?<b>o)/.match("hello").NAME;; /(l)/.match("hello").NAME;; /(?<a>l)/.match("hello").NAME(symbolize_names: true)
  names;; /(?<a>l)(?<b>o)/.match("hello").NAME;; /(l)/.match("hello").NAME
  hash;; /l/.match("hello").hash == /l/.match("hello").hash;; /l/.match("hello").hash == /e/.match("hello").hash
  inspect to_s;; /l(l)/.match("hello").NAME;; /(?<a>l)/.match("hello").NAME;; /(z)?l/.match("hello").NAME
  length size;; /l(l)/.match("hello").NAME;; /l/.match("hello").NAME;; /(z)?(l)/.match("hello").NAME
  pre_match post_match;; /l+/.match("hello").NAME;; /h/.match("hello").NAME;; /o/.match("hello").NAME
  regexp string;; /l/.match("hello").NAME;; /a(b)/.match("abc").NAME;; /(?<x>b)/i.match("abc").NAME
  to_a;; /(l)(o)/.match("hello").NAME;; /l/.match("hello").NAME;; /(z)?l/.match("hello").NAME
  values_at;; /(l)(o)/.match("hello").NAME(0, 2);; /(l)(o)/.match("hello").NAME(1);; /(l)(o)/.match("hello").NAME(-1);; /(?<a>l)/.match("hello").NAME(:a)
  initialize_copy;; /l/.match("hello").dup;; /l/.match("hello").clone[0];; /l/.match("hello").dup == /l/.match("hello")
C

ClassSpec.find('Encoding').usual <<~'C'
  ._load;; Encoding._load("UTF-8");; Encoding._load("a")
  .aliases;; Encoding.aliases["BINARY"];; Encoding.aliases["ASCII"]
  .compatible?;; Encoding.compatible?("a", "b");; Encoding.compatible?("\u00e9", "\xff".b);; Encoding.compatible?("a", "b".b)
  .default_external;; Encoding.default_external;; Encoding.default_external.name
  .default_internal;; Encoding.default_internal;; Encoding.default_internal.nil?
  .find;; Encoding.find("UTF-8");; Encoding.find("utf-8");; Encoding.find("ASCII-8BIT");; Encoding.find("US-ASCII");; Encoding.find("zork")
  .list;; Encoding.list.include?(Encoding::UTF_8);; Encoding.list.class
  .locale_charmap;; Encoding.locale_charmap;; Encoding.locale_charmap.class
  .name_list;; Encoding.name_list.include?("UTF-8");; Encoding.name_list.class
  name to_s names inspect;; Encoding::UTF_8.NAME;; Encoding::US_ASCII.NAME;; Encoding::BINARY.NAME;; "a".encoding.NAME
  ascii_compatible? dummy?;; Encoding::UTF_8.NAME;; Encoding::US_ASCII.NAME;; Encoding::UTF_16LE.NAME;; Encoding::UTF_7.NAME
  _dump;; Encoding::UTF_8.send(:_dump);; Encoding::BINARY.send(:_dump)
C

ClassSpec.find('Enumerator::Lazy').usual <<~'C'
  collect map;; (1..3).lazy.NAME { |x| x * 2 }.to_a;; (1..).lazy.NAME { |x| x * 2 }.first(2);; [1].lazy.NAME { |x| x }
  collect_concat flat_map;; (1..3).lazy.NAME { |x| [x, x] }.to_a;; (1..).lazy.NAME { |x| [x, x] }.first(3);; [1].lazy.NAME { |x| x }.to_a
  filter find_all select reject;; (1..6).lazy.NAME(&:even?).to_a;; (1..).lazy.NAME(&:even?).first(2);; [1].lazy.NAME { |x| x }
  filter_map;; (1..6).lazy.NAME { |x| x * 2 if x.even? }.to_a;; (1..).lazy.NAME { |x| x * 2 if x.even? }.first(2)
  take_while drop_while;; (1..6).lazy.NAME { |x| x < 4 }.to_a;; [5].lazy.NAME { |x| x < 4 }.to_a;; (1..6).lazy.NAME { |x| x < 4 }.first(1)
  take drop;; (1..6).lazy.NAME(2).to_a;; (1..6).lazy.NAME(0).to_a;; (1..6).lazy.NAME(9).to_a;; (1..).lazy.NAME(2).first(1)
  chunk;; [1, 1, 2].lazy.NAME { |x| x.odd? }.to_a;; [1, 1, 2].lazy.NAME(&:odd?).first(1)
  chunk_while slice_when;; [1, 2, 4].lazy.NAME { |a, b| b == a + 1 }.to_a;; [1, 2, 4].lazy.NAME { |a, b| b == a + 1 }.first(1)
  slice_before slice_after;; [1, 2, 3].lazy.NAME(&:even?).to_a;; ["a", "b"].lazy.NAME("b").to_a
  compact;; [1, nil, 2].lazy.NAME.to_a;; [nil].lazy.NAME.to_a;; [1, nil].lazy.NAME.first
  eager lazy;; [1, 2].lazy.NAME.to_a;; [1, 2].lazy.NAME.first(1);; [1, 2].lazy.NAME.class
  uniq;; [1, 1, 2].lazy.NAME.to_a;; [1, 2, 3].lazy.NAME(&:odd?).to_a;; [1, 1, 2].lazy.NAME.first(1)
  tap_each;; (1..3).lazy.NAME { |x| y << x }.to_a;; (1..).lazy.NAME { |x| y << x }.first(2)
  each_with_index with_index;; ["a", "b"].lazy.NAME.to_a;; ["a", "b"].lazy.NAME.map { |x, i| x * (i + 1) }.to_a;; (5..).lazy.NAME.first(2)
  grep;; [1, "a", 2].lazy.NAME(Integer).to_a;; ["ab", "c"].lazy.NAME(/a/).first(1);; [1, "a"].lazy.NAME(Integer) { |x| x * 2 }.to_a
  grep_v;; [1, "a", 2].lazy.NAME(Integer).to_a;; ["ab", "c"].lazy.NAME(/a/).first(1);; [1, "a"].lazy.NAME(String) { |x| x * 2 }.to_a
  zip;; [1, 2].lazy.NAME([3, 4]).to_a;; [1, 2].lazy.NAME([3]).to_a;; (1..).lazy.NAME(5..).first(2)
  enum_for to_enum;; [1, 2, 3].lazy.NAME(:each_slice, 2).to_a;; [1, 2].lazy.NAME.to_a
  force;; [1, 2].lazy.NAME;; (1..3).lazy.map { |x| x * 2 }.NAME;; [].lazy.NAME
  initialize;; Enumerator::Lazy.new([1, 2, 3]) { |out, x| out << x * 2 }.to_a;; Enumerator::Lazy.new([1, 2, 3]) { |out, x| out << x if x > 1 }.first(1)
C

ClassSpec.find('Marshal').usual <<~'C'
  .dump;; Marshal.dump(1);; Marshal.dump("abc");; Marshal.dump([1, "a", :b, nil, true]);; Marshal.dump({a: 1, "b" => 2.5});; Marshal.dump(1.5);; Marshal.dump(:a);; Marshal.dump(proc { 1 })
  .load .restore;; Marshal.NAME(Marshal.dump(1));; Marshal.NAME(Marshal.dump("abc"));; Marshal.NAME(Marshal.dump([1, "a", :b, nil, true]));; Marshal.NAME(Marshal.dump({a: 1, "b" => [2.5]}));; Marshal.NAME(Marshal.dump(Ivars.new(1, "x")));; Marshal.NAME(Marshal.dump(Pt3.new(1, 2)));; Marshal.NAME(Marshal.dump(2**70));; Marshal.NAME("")
C

ClassSpec.find('KernelConvert').usual <<~'C'
  Integer;; NAME("42");; NAME("-7");; NAME("0x1f");; NAME(3.7);; NAME("abc");; NAME("ff", 16);; NAME("abc", exception: false);; NAME(nil);; NAME("1_000")
  Float;; NAME("1.5");; NAME(3);; NAME("abc");; NAME("abc", exception: false);; NAME("1e3");; NAME(nil)
  String;; NAME(5);; NAME(:a);; NAME(nil);; NAME([1, 2]);; NAME("a")
  Array;; NAME(nil);; NAME([1]);; NAME(1..3);; NAME({a: 1});; NAME("a")
  Hash;; NAME({a: 1});; NAME(nil);; NAME([]);; NAME([[1, 2]])
  Rational;; NAME(1, 2);; NAME("1/3");; NAME(0.5);; NAME(3);; NAME("abc");; NAME(1, 0)
  Complex;; NAME(1, 2);; NAME("1+2i");; NAME(3);; NAME("abc")
  format sprintf;; NAME("%d", 5);; NAME("%05.2f", 3.14159);; NAME("%s and %s", "a", :b);; NAME("%-5s|%5s|", "a", "b");; NAME("%x %o %b", 255, 8, 5);; NAME("%<a>d", a: 1);; NAME("%{a}", a: 1);; NAME("%+d", 5);; NAME("%e", 12345.678);; NAME("%d")
C
