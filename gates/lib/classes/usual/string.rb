ClassSpec.find('String').usual <<~'C'
  .new;; String.new("abc");; String.new;; String.new("a b").size
  .try_convert;; String.try_convert("abc");; String.try_convert(5);; String.try_convert(nil)
  %;; "%d items" % 3;; "%s is %d" % ["Ann", 30];; "%05.2f" % 3.14159;; "%-5s|" % "ab";; "%x" % 255;; "%.1f%%" % 12.34;; "%03d" % 7;; "%s" % :a;; "%{a}-%{b}" % {a: 1, b: 2}
  *;; "ab" * 3;; "-" * 10;; "a" * 0;; "a" * -1
  +;; "foo" + "bar";; "" + "a";; "a" + "b" + "c";; "a" + 1
  +@;; +"abc";; (+"abc").frozen?;; +"abc".freeze
  -@ dedup;; "abc".NAME;; "abc".NAME.frozen?;; "a b".NAME
  <<;; r = +"foo"; r << "bar";; r = +""; r << "a" << "b";; r = +"a"; r << 98
  <=>;; "a" <=> "b";; "b" <=> "a";; "a" <=> "a";; "a" <=> "ab";; "a" <=> 1
  == === eql?;; "a".NAME("a");; "a".NAME("b");; "a".NAME(:a);; "a".NAME(1);; "abc".NAME("abcd")
  =~;; "hello" =~ /ll/;; "hello" =~ /z/;; "abc123" =~ /\d+/
  [] slice;; "hello".NAME(0);; "hello".NAME(-1);; "hello".NAME(1, 3);; "hello".NAME(1..3);; "hello".NAME(1..);; "hello".NAME(9);; "hello".NAME("ell");; "hello".NAME(/l+/);; "hello".NAME(0...2);; "key=val".NAME(/(\w+)=(\w+)/, 2)
  []=;; r = +"hello"; r[0] = "J";; r = +"hello"; r[1, 3] = "ipp"; r;; r = +"hello"; r["ell"] = "ey"; r;; r = +"hello"; r[1..2] = ""; r;; r = +"hello"; r[/l+/] = "L"; r
  append_as_bytes;; r = +"a"; r.NAME("b");; r = +"a"; r.NAME(98, "c");; r = +""; r.NAME(65, 66)
  ascii_only?;; "abc".NAME;; "\u00e9".NAME;; "".NAME
  b;; "abc".b;; "abc".b.encoding;; "\u00e9".b
  bit_get;; "a".NAME(0);; "a".NAME(1);; "ab".NAME(0, 8);; "ab".NAME(0..7)
  bit_set?;; "a".NAME(0);; "a".NAME(1);; "a".NAME(5)
  bit_set bit_clear bit_flip;; r = +"a"; r.NAME(1);; r = +"a"; r.NAME(0);; r = +"ab"; r.NAME(8, 2)
  bit_put;; r = +"a"; r.NAME(1, 1);; r = +"a"; r.NAME(0, 0);; r = +"ab"; r.NAME(0, 8, 99)
  bit_count;; "a".NAME;; "abc".NAME;; "".NAME;; "ab".NAME(0, 8)
  bit_index;; "a".NAME(1);; "a".NAME(0);; "ab".NAME(1, 8)
  bitwise_and bitwise_or bitwise_xor;; "ab".NAME("cd");; "a".NAME("a");; "ab".NAME("  ")
  bitwise_and! bitwise_or! bitwise_xor!;; r = +"ab"; r.NAME("cd");; r = +"a"; r.NAME("a");; r = +"ab"; r.NAME("  ")
  bitwise_not;; "a".NAME;; "ab".NAME;; "".NAME
  bitwise_not!;; r = +"a"; r.NAME;; r = +"ab"; r.NAME;; r = +""; r.NAME
  byteindex index;; "hello".NAME("l");; "hello".NAME("z");; "hello".NAME("l", 3);; "hello".NAME(/[aeiou]/);; "hello".NAME("")
  byterindex rindex;; "hello".NAME("l");; "hello".NAME("z");; "hello".NAME("l", 2);; "hello".NAME(/[aeiou]/)
  bytes;; "abc".NAME;; "".NAME;; "\u00e9".NAME
  bytesize;; "abc".NAME;; "".NAME;; "\u00e9".NAME
  byteslice;; "hello".NAME(0);; "hello".NAME(1, 3);; "hello".NAME(1..2);; "hello".NAME(9)
  bytesplice;; r = +"hello"; r.NAME(0, 2, "J");; r = +"hello"; r.NAME(1..2, "xy"); r;; r = +"hello"; r.NAME(0, 2, "abcd", 1, 2); r
  capitalize;; "hello".NAME;; "HELLO world".NAME;; "".NAME;; "1a".NAME
  upcase downcase swapcase;; "Hello".NAME;; "hello world".NAME;; "ABC".NAME;; "a1B2".NAME;; "\u00e9".NAME
  capitalize! upcase! downcase! swapcase!;; r = +"Hello"; r.NAME;; r = +"abc"; r.NAME;; r = +"ABC"; r.NAME;; r = +"12"; r.NAME
  casecmp casecmp?;; "a".NAME("A");; "abc".NAME("abd");; "ABC".NAME("abc");; "b".NAME("a");; "a".NAME(1)
  center ljust rjust;; "ab".NAME(6);; "ab".NAME(7, "*");; "ab".NAME(1);; "abc".NAME(10, "12")
  chars;; "abc".NAME;; "".NAME;; "a b".NAME;; "\u00e9a".NAME
  chomp;; "abc\n".NAME;; "abc".NAME;; "abc\r\n".NAME;; "abc".NAME("c");; "a\n\n".NAME
  chomp!;; r = +"abc\n"; r.NAME;; r = +"abc"; r.NAME;; r = +"abc"; r.NAME("bc")
  chop;; "abc".NAME;; "a\r\n".NAME;; "".NAME
  chop!;; r = +"abc"; r.NAME;; r = +""; r.NAME;; r = +"a\r\n"; r.NAME
  chr;; "abc".NAME;; "".NAME;; "x".NAME
  clear;; r = +"abc"; r.NAME;; r = +""; r.NAME;; r = +"a"; r.NAME.size
  codepoints;; "abc".NAME;; "\u00e9".NAME;; "".NAME
  concat;; r = +"a"; r.NAME("b");; r = +"a"; r.NAME("b", "c");; r = +"a"; r.NAME;; r = +"a"; r.NAME(98)
  prepend;; r = +"a"; r.NAME("b");; r = +"a"; r.NAME("b", "c");; r = +"world"; r.NAME("hello ")
  count;; "hello".NAME("l");; "hello world".NAME("lo");; "hello".NAME("a-h");; "hello".NAME("^l");; "hello".NAME("z")
  crypt;; "abc".NAME("ab");; "password".NAME("xy");; "".NAME("ab")
  delete;; "hello".NAME("l");; "hello".NAME("a-h");; "hello".NAME("^l");; "hello".NAME("z")
  delete!;; r = +"hello"; r.NAME("l");; r = +"hello"; r.NAME("z");; r = +"hello"; r.NAME("a-h")
  delete_prefix;; "hello".NAME("he");; "hello".NAME("lo");; "hello".NAME("")
  delete_suffix;; "hello".NAME("lo");; "file.rb".NAME(".rb");; "hello".NAME("he")
  delete_prefix!;; r = +"hello"; r.NAME("he");; r = +"hello"; r.NAME("lo");; r = +"aab"; r.NAME("a")
  delete_suffix!;; r = +"hello"; r.NAME("lo");; r = +"hello"; r.NAME("he");; r = +"file.rb"; r.NAME(".rb")
  dump inspect;; "abc".NAME;; "a\nb\t".NAME;; "say \"hi\"".NAME;; "back\\slash".NAME;; "".NAME
  dup;; "abc".NAME;; "abc".freeze.NAME.frozen?;; r = +"a"; d = r.NAME; d << "b"; [r, d]
  each_byte;; "abc".NAME { |x| y << x };; "abc".NAME.to_a;; "".NAME { |x| y << x }
  each_char;; "abc".NAME { |x| y << x };; "abc".NAME.to_a;; "ab".NAME.with_index.to_a;; "ab".NAME.map { |x| x * 2 }
  each_codepoint;; "abc".NAME { |x| y << x };; "abc".NAME.to_a;; "\u00e9".NAME.to_a
  each_grapheme_cluster;; "abc".NAME { |x| y << x };; "abc".NAME.to_a;; "ab".NAME.size
  each_line;; "a\nb\n".NAME { |x| y << x };; "a\nb".NAME.to_a;; "a\nb\n".NAME(chomp: true) { |x| y << x };; "a,b".NAME(",").to_a
  lines;; "a\nb\n".NAME;; "a\nb".NAME(chomp: true);; "".NAME;; "a\n\nb".NAME
  empty?;; "".NAME;; "a".NAME;; " ".NAME
  encode;; "abc".NAME("UTF-8");; "abc".NAME("US-ASCII").encoding;; "\u00e9".NAME("UTF-8")
  encode!;; r = +"abc"; r.NAME("UTF-8");; r = +"abc"; r.NAME("US-ASCII"); r.encoding;; r = +"a"; r.NAME("UTF-8").equal?(r)
  encoding;; "abc".NAME;; "abc".b.NAME;; "\u00e9".NAME.name
  force_encoding;; r = +"abc"; r.NAME("BINARY");; r = +"abc"; r.NAME("UTF-8").encoding;; r = "\xc3\xa9".b; r.NAME("UTF-8")
  end_with?;; "hello".NAME("lo");; "hello".NAME("he");; "a.rb".NAME(".py", ".rb");; "a".NAME
  start_with?;; "hello".NAME("he");; "hello".NAME("lo");; "hello".NAME("x", "h");; "hello".NAME(/h./)
  freeze;; "abc".NAME;; "abc".NAME.frozen?;; r = +"a"; r.NAME.equal?(r)
  getbyte;; "abc".NAME(0);; "abc".NAME(-1);; "abc".NAME(5)
  grapheme_clusters;; "abc".NAME;; "".NAME;; "a b".NAME
  gsub;; "hello".NAME("l", "L");; "hello".NAME(/[el]/, "*");; "hello".NAME(/l/) { |x| x.upcase };; "a-b-c".NAME("-", "");; "hello".NAME(/z/, "x");; "John Smith".NAME(/(\w+) (\w+)/, '\2 \1');; "cat".NAME(/[aeiou]/, "a" => "1")
  gsub!;; r = +"hello"; r.NAME("l", "L");; r = +"hello"; r.NAME(/z/, "x");; r = +"hello"; r.NAME(/l/) { |x| x.upcase }
  sub;; "hello".NAME("l", "L");; "hello".NAME(/[el]/, "*");; "hello".NAME(/l/) { |x| x.upcase };; "hello".NAME("z", "x")
  sub!;; r = +"hello"; r.NAME("l", "L");; r = +"hello"; r.NAME(/z/, "x");; r = +"hello"; r.NAME(/l/) { |x| x.upcase }
  hash;; "a".NAME == "a".NAME;; "a".NAME == "b".NAME;; {"a" => 1}["a"]
  hex;; "ff".NAME;; "0x1f".NAME;; "z".NAME;; "-a".NAME
  oct;; "17".NAME;; "0x1f".NAME;; "9".NAME;; "-7".NAME;; "0b11".NAME
  include?;; "hello".NAME("ell");; "hello".NAME("z");; "hello".NAME("");; "hello".NAME(1)
  insert;; r = +"abc"; r.NAME(1, "X");; r = +"abc"; r.NAME(-1, "X");; r = +"abc"; r.NAME(0, "X");; r = +"abc"; r.NAME(9, "X")
  intern to_sym;; "abc".NAME;; "a b".NAME;; "foo=".NAME
  length size;; "abc".NAME;; "".NAME;; "\u00e9a".NAME;; "a b c".NAME
  lstrip rstrip strip;; "  ab  ".NAME;; "ab".NAME;; "\t\n a b \n".NAME;; "".NAME
  lstrip! rstrip! strip!;; r = +"  ab  "; r.NAME;; r = +"ab"; r.NAME;; r = +"\ta b\n"; r.NAME
  match;; "hello".NAME(/l(l)/);; "hello".NAME(/z/);; "hello".NAME("ll");; "ab12".NAME(/(?<n>\d+)/)[:n]
  match?;; "hello".NAME(/ll/);; "hello".NAME(/z/);; "hello".NAME("l");; "hello".NAME(/h/, 1)
  next succ;; "a".NAME;; "az".NAME;; "zz".NAME;; "a9".NAME;; "1".NAME;; "Zz".NAME;; "file1".NAME
  next! succ!;; r = +"a"; r.NAME;; r = +"az"; r.NAME;; r = +"9"; r.NAME
  ord;; "a".NAME;; "A".NAME;; "abc".NAME;; "\u00e9".NAME;; "".NAME
  partition;; "a=b=c".NAME("=");; "abc".NAME("z");; "a1b".NAME(/\d/)
  rpartition;; "a=b=c".NAME("=");; "abc".NAME("z");; "a1b2".NAME(/\d/)
  replace;; r = +"abc"; r.NAME("x");; r = +"abc"; r.NAME("");; r = +""; r.NAME("hello")
  reverse;; "abc".NAME;; "".NAME;; "\u00e9a".NAME;; "a b".NAME
  reverse!;; r = +"abc"; r.NAME;; r = +""; r.NAME;; r = +"ab"; r.NAME
  scan;; "a1b22".NAME(/\d+/);; "hello".NAME("l");; "a=1 b=2".NAME(/(\w)=(\d)/);; "hello".NAME(/z/);; "ab".NAME(/./) { |x| y << x }
  scrub;; "abc".NAME;; "ab\xff".NAME;; "ab\xff".NAME("?")
  scrub!;; r = +"abc"; r.NAME;; r = +"ab\xff"; r.NAME;; r = +"ab\xff"; r.NAME("?")
  setbyte;; r = +"abc"; r.NAME(0, 65); r;; r = +"abc"; r.NAME(-1, 90);; r = +"abc"; r.NAME(9, 1)
  slice!;; r = +"hello"; r.NAME(0);; r = +"hello"; r.NAME(1, 3);; r = +"hello"; r.NAME(1..2);; r = +"hello"; r.NAME("ell");; r = +"hello"; r.NAME(9)
  split;; "a b c".NAME;; "a,b,c".NAME(",");; "a,b,c".NAME(",", 2);; "abc".NAME("");; "a1b2c".NAME(/\d/);; " a  b ".NAME;; "".NAME;; "a, b".NAME(", ")
  squeeze;; "aabbcc".NAME;; "aabbcc".NAME("a");; "a  b".NAME(" ");; "abc".NAME
  squeeze!;; r = +"aabbcc"; r.NAME;; r = +"aabbcc"; r.NAME("a");; r = +"abc"; r.NAME
  sum;; "abc".NAME;; "".NAME;; "hello".NAME(8)
  to_c;; "1+2i".NAME;; "3".NAME;; "abc".NAME
  to_f;; "1.5".NAME;; "3".NAME;; "abc".NAME;; "1.5abc".NAME;; "-2.25".NAME;; "1e3".NAME
  to_i;; "42".NAME;; "-7".NAME;; "12abc".NAME;; "abc".NAME;; "ff".NAME(16);; "101".NAME(2);; "3.7".NAME;; " 5 ".NAME;; "1_000".NAME
  to_r;; "1/2".NAME;; "0.75".NAME;; "3".NAME;; "abc".NAME
  to_s to_str;; "abc".NAME;; "".NAME;; r = +"a"; r.NAME.equal?(r)
  tr;; "hello".NAME("el", "ip");; "hello".NAME("a-y", "b-z");; "hello".NAME("^l", "*");; "hello".NAME("l", "")
  tr_s;; "hello".NAME("l", "r");; "aabbcc".NAME("ab", "x");; "hello".NAME("z", "x")
  tr!;; r = +"hello"; r.NAME("el", "ip");; r = +"hello"; r.NAME("z", "x");; r = +"hello"; r.NAME("a-y", "b-z")
  tr_s!;; r = +"hello"; r.NAME("l", "r");; r = +"hello"; r.NAME("z", "x");; r = +"aabb"; r.NAME("ab", "x")
  undump;; "\"abc\"".NAME;; "a\nb".dump.NAME;; "abc".NAME
  unicode_normalize;; "abc".NAME;; "\u00e9".NAME;; "e\u0301".NAME(:nfc);; "\u00e9".NAME(:nfd).size
  unicode_normalize!;; r = +"abc"; r.NAME;; r = +"e\u0301"; r.NAME;; r = +"\u00e9"; r.NAME(:nfd); r.size
  unicode_normalized?;; "abc".NAME;; "\u00e9".NAME;; "e\u0301".NAME
  unpack;; "abc".NAME("C*");; "abc".NAME("a1 a1");; "ab".NAME("b*");; "\x01\x02".NAME("n");; "616263".NAME("H*");; "YWJj".NAME("m")
  unpack1;; "abc".NAME("C");; "abc".NAME("a2");; "abc".NAME("H*");; "YWJj".NAME("m")
  upto;; "a".NAME("e").to_a;; "a".NAME("c") { |x| y << x };; "08".NAME("11").to_a;; "a".NAME("c", true).to_a
  valid_encoding?;; "abc".NAME;; "\xff".NAME;; "\u00e9".NAME
  initialize;; String.new("abc");; r = +"a"; r.send(:initialize, "b");; String.new("x").encoding
  initialize_copy;; r = +"abc"; r.send(:initialize_copy, "x");; r = +"abc"; r.clone;; r = +"abc"; r.dup << "d"
C
