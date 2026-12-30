# Regexps with strings that they match, for String, Regexp and MatchData.
module Matching
  PAIRS = [['/l+/', '"hello world"'], ['/(\w+) (\w+)/', '"hello big world"'], ['/(?<first>\w)(?<rest>\w*)/', '"hello"'], ['/(a)(b)?/', '"ac"'], ['/(a)|(b)/', '"b"'], ['/\A\d+/', '"12abc"'], ['/x*/', '"abc"'],
           ['/(?<y>\d+)-(?<m>\d+)/', '"on 2024-05"'], ['/\s+/', '"a  b\tc"'], ['/[aeiou]/', '"hello"'], ['/HELLO/i', '"say hello"'], ['/a.c/m', '"a\nc"'], ['/^b/', '"a\nb"'], ['/o\b/', '"foo boo"'], ['/(?=l)/', '"hello"'],
           ['/(?<!h)e/', '"hexe"'], ['/(l)\1/', '"hello"'], ['/\u00e9/', '"caf\u00e9 \u00e9t\u00e9"'], ['/[[:upper:]]/', '"a\u00c9B"'], ['/\p{Alpha}+/', '"12 \u65e5\u672c x"'], ['/(.)(.)(.)/', '"\u65e5a\u{1F600}"'], ['/z/', '"abc"'],
           ['/$/', '"ab\n"'], ['/(?:ab)+/', '"xababy"'], ['/(a(b(c)))/', '"abc"'], ['/a{2,3}?/', '"aaaa"'], ['/(?<n>a)|(?<n>b)/', '"b"'], ['/,/', '"a,b,,c"'], ['/\h+/', '"xyzFF0"'], ['/\R/', '"a\r\nb"'], ['/(?i)a(?-i)b/', '"Ab"'],
           ['/\X/', '"e\u0301x"'], ['/\d+(?=%)/', '"50 60%"'], ['/(?>a+)b/', '"aaab"'], ['/[^a-y]+/', '"abczz1"'], ['/\Ah.*o\z/', '"hello"'], ['/ a b /x', '"cab"'], ['/(\d)(\d)?(\d)?/', '"7 89"'], ['/\//', '"a/b"']].freeze
  def k_pair_of_match = pick(PAIRS)
  def k_regexp = pick(PAIRS)[0]
  def k_subject = chance(0.6) ? pick(PAIRS)[1] : k_text
  def b_match = pick(['{ |x| y << x; x.to_s.upcase }', '{ |x| y << [$~[0], $~.begin(0)]; x }', '{ |x| y << [$&, $1]; "<#{x}>" }', '{ |x| y << x; nil }', '{ |x| y << x; 5 }', '{ y << $~.pre_match; "" }'])
end
Generator.include Matching

ClassSpec.define 'String' do
  many '%', '[]', '[]=', 'gsub', 'sub', 'split', 'scan', 'unpack', 'tr', 'inspect', 'encode', 'succ', 'to_f', 'to_i'
  kind('mutation', 'r << "z"', 'r.clear', 'r.replace("new")', 'r[0] = "Q"', 'r.chop!')
  kind('string') { chance(0.75) ? k_text : k_subject }
  recv { value('string') }
  kind('idx') { chance(0.87) ? rng.rand(-9..9).to_s : pick(%w[1.9 ToInt.new(1) nil 2**64 :a -2**64 2**62]) }
  kind('len') { chance(0.88) ? rng.rand(-1..7).to_s : pick(%w[ToInt.new(2) 2**62 1.5 nil "1" 2**64]) }
  kind('span') { a, b = rng.rand(-7..7), rng.rand(-7..8); chance(0.92) ? pick(["(#{a}..#{b})", "(#{a}...#{b})", "(#{a}..)", "(..#{b})"]) : pick(['(1.5..3)', '("a".."b")', '(nil..nil)', '(0..2**64)', '((0..4) % 2)']) }
  kind('width') { chance(0.88) ? rng.rand(-1..14).to_s : pick(%w[ToInt.new(9) 7.9 nil "9" 2**64]) }
  kind('pad') { chance(0.8) ? pick(['"*"', '"ab"', '"\u00e9"', '" "', '"\u65e5x"']) : pick(['""', 'nil', '5', 'ToStr.new("-")', '"\xff"', '"\u00e9".b']) }
  # places inside most strings, for the methods that raise outside
  kind('spot') { chance(0.88) ? rng.rand(-3..3).to_s : value('idx') }
  kind('spotspan') { a = rng.rand(-3..3); chance(0.88) ? pick(["(#{a}..#{a + 1})", "(#{a}...#{rng.rand(-2..5)})", "(#{a}..)", "(..#{a})"]) : value('span') }
  # a piece that is likely to occur
  kind('sub') { chance(0.85) ? pick(['"l"', '"lo"', '"a"', '"b"', '"ab"', '"o"', '" "', '","', '""', '"\u00e9"', '"\n"', '"x"', '"hello"', '"H"', '"\u672c"', '"1"']) : k_str }
  kind('pat') { chance(0.45) ? value('sub') : k_regexp }
  kind('string2') { chance(0.86) ? value('string') : pick(['nil', '1', ':a', 'ToStr.new("b")', 'ToStr.new(1)', 'Object.new', '["a"]']) }
  # more strings of one size, for the methods that want equal sizes
  kind('same') { chance(0.8) ? pick(['"\xf0\x0f"', '"ab"', '"\x00\xff"', '"zz"', '"\u00e9"', '"\x01\x80".b']) : value('string2') }
  kind('repl') { chance(0.88) ? pick(['"*"', '""', '"<\\\\0>"', '"\\\\1-\\\\2"', '"[\\\\k<first>]"', '"\\\\\\\\"', '"\u00e9"', '"\\\\&\\\\&"', '"\\\\`|\\\\\'"', '"#"', '"\\\\9"']) : pick(['nil', '1', 'ToStr.new("t")', ':a']) }
  kind('table') { chance(0.7) ? pick(['{"l" => "L", "o" => 0}', '{"a" => "1"}', '{}', 'Hash.new("d")', 'Hash.new { |h, k| k * 2 }', '{" " => nil}']) : 'ToHash.new({"l" => "Q"})' }
  kind('set') { chance(0.9) ? pick(['"a-y"', '"l"', '"lo"', '"^l"', '"a-c"', '"^a-z"', '"\u00e9"', '" "', '"\\\\-l"', '"a\\\\-c"', '"-"', '"^"', '""', '"x-z"', '"A-Z"', '"\u3000-\u9fff"', '"0-9"', '"el"']) : pick(['nil', '1', '"z-a"', 'ToStr.new("l")', ':l', '"\xff"']) }
  kind('fold') { pick(%w[:ascii :ascii :turkic :lithuanian :fold :nope nil "ascii"]) }
  kind('limit') { chance(0.9) ? pick(%w[0 1 2 3 -1 -2 5]) : pick(%w[nil "2" 1.9 ToInt.new(2) 2**64]) }
  kind('sep') { chance(0.85) ? pick(['","', '" "', '""', 'nil', '"l"', '", "', '"\n"', '"ab"', '"\u00e9"']) : pick(['1', ':a', 'ToStr.new(",")', '"\xff"']) }
  kind('eol') { chance(0.88) ? pick(['"\n"', '"\r\n"', '""', 'nil', '"o"', '"\n\n"', '"x\n"', '"lo"', '"c"']) : pick(['1', 'ToStr.new("\n")', ':a']) }
  kind('enc') { chance(0.85) ? pick(['"UTF-8"', 'Encoding::UTF_8', '"ASCII-8BIT"', '"BINARY"', '"US-ASCII"', 'Encoding::US_ASCII', 'Encoding::BINARY', '"utf-8"', '"ascii"']) : pick(['"nope"', 'nil', '1', '"ISO-8859-1"', '"UTF-16LE"', '"UTF-16BE"', 'ToStr.new("UTF-8")', '"UTF-32LE"']) }
  kind('how') { pick(%w[:replace nil :nope]) }
  kind('xml') { pick(%w[:text :attr :nope]) }
  kind('radix') { chance(0.85) ? pick(%w[2 8 10 16 36 0 3]) : pick(%w[1 37 -2 nil "10" ToInt.new(16) 2**64 -16]) }
  kind('byte') { chance(0.88) ? pick([rng.rand(0..255).to_s, '65', '0', '255']) : pick(%w[256 -1 nil "a" 2**64 1.9 ToInt.new(66)]) }
  kind('salt') { pick(['"ab"', '"zz"', '"./"', '"a"', '""', 'nil', '"abc"']) }
  kind('form') { chance(0.88) ? pick(%w[:nfc :nfd :nfkc :nfkd]) : pick(%w[:nope nil "nfc"]) }
  kind('bit') { chance(0.9) ? rng.rand(0..17).to_s : pick(%w[-1 nil 1.9 "1" 2**64 ToInt.new(3) 2**62]) }
  kind('bitlen') { chance(0.88) ? rng.rand(0..9).to_s : pick(%w[-1 nil 1.9 100 2**64 ToInt.new(3)]) }
  kind('bitspan') { a, b = rng.rand(0..10), rng.rand(3..20); chance(0.9) ? pick(["(#{a}..#{b})", "(#{a}...#{b})", "(#{a}..)", "(..#{b})", "(#{a}..#{a + 3})"]) : pick(['(3..-1)', '(-1..3)', '(9..2)', '(nil..nil)', '((0..4) % 2)']) }
  kind('zeroone') { chance(0.9) ? pick(%w[0 1 1]) : pick(%w[2 -1 nil true 1.0 ToInt.new(1)]) }
  kind('value') { chance(0.9) ? pick(%w[0 1 3 5 10 175 255]) : pick(%w[-1 nil 2**70 "1" 1.5 ToInt.new(2)]) }
  kind('order') { pick(%w[true false false nil 1]) }
  recv_for('bit_get bit_set? bit_set bit_clear bit_flip bit_put bit_count bit_index bitwise_not bitwise_not!') do
    pick(['"\xaa\x55"', '"\xff\x00"', '"\x00\x00\x00"', '"ab"', '""', '"\x0f\xf0\x3c".b', '"\u00e9"', '"\x01\x80".b', '"hello world"', '"\x80".b', "\"\\x#{format('%02x', rng.rand(256))}\\x#{format('%02x', rng.rand(256))}\".b"])
  end
  recv_for('bitwise_and bitwise_and! bitwise_or bitwise_or! bitwise_xor bitwise_xor!') { chance(0.88) ? pick(['"\xaa\x55"', '"\xff\x00"', '"ab"', '"\u00e9"', '"\x0f\xf0".b', '"Zz"']) : pick(['""', '"abc"', '"\x80".b']) }
  recv_for('to_i to_f to_r to_c hex oct') do
    pick(['"42"', '"-17abc"', '"  12"', '"1_000"', '"1__0"', '"_1"', '"0x1F"', '"0b101"', '"0o17"', '"017"', '"z"', '"12e3"', '"1.5"', '"-.5"', '"1."', '"1e"', '"1.5e-3x"', '"1/3"', '" 2/4 "', '"1.2/3"', '"3+4i"', '"-i"', '"1@2"', '"2.5-1/2i"', '"i"', '""', '"abc"', '"99999999999999999999"', '"0x"',
          '"-0x1f"', '"0b12"', '"ff"', '"1e400"', '"-0"', '"1_2.3_4"', '"Infinity"', '"\u00e9"', '"+5"', '"- 5"', '"5\0"', '"1e1000"', '"0.1e1"', '"1/0"', '"08"', rng.rand(-10**20..10**20).to_s.dump, "#{(rng.rand * 1000).round(rng.rand(1..12))}".dump, '"\n7"', '"1E5"', '"0x1.8p1"'])
  end
  recv_for('succ succ! next next! upto') { pick(['"a"', '"az"', '"zz"', '"Zz"', '"a9"', '"Az"', '"zZ9"', '"-9"', '"1.9"', '""', '"\xff"', '"<<koala>>"', '"***"', '"1.9.9"', '"\u3042"', '"\u00e9"', '"a-"', '"9"', '"-"', '"\xff\xff".b', '"a!z"', '"\u{10ffff}"', k_word, k_word]) }
  recv_for('undump') { pick(['"\"abc\""', '"\"\\\\u00e9\\\\n\""', '"\"\\\\xE3\\\\x81\""', '"abc"', '"\"abc"', '"\"\\\\u{65e5 672c}\""', '"\"\\\\e\\\\\"\""', '"\"\\\\x\""', '"\"a\".dup.force_encoding(\"UTF-16LE\")"', '""', "#{k_text}.dump", "#{k_text}.dump", '"\"\\\\\#{x}\""', '"\"\u00e9\""']) }
  recv_for('unpack unpack1') { '""' }
  recv_for('%') { '"%d"' }

  # a format with data that suits it
  kind('unpacked') do
    parts = Array.new(rng.rand(1..3)) do
      dir = pick(%w[C c S s S> s< L l> L< Q q> n N v V U w a A Z B b H h m m0 M u x X @ D d f e E g G j J I i! l_])
      dir == 'm0' ? dir : "#{dir}#{pick(['', '', '1', '2', '3', '*'])}"
    end
    parts << pick(%w[y % C- @99 a!]) if chance(0.08)
    data = pick(['"abcdefghij"', '"\x00\x01\x02\x03\x04\x05\x06\x07\x08\x09".b', '"\xff\xfe\xfd\xfc\xfb\xfa\xf9\xf8".b', '"\u00e9\u65e5"', '"YWJj\n"', '"YWJjZGU="', '"ab\0\0 "', '"  x "', '"=41=\nb=C3"', '"#86)C\n"', '""', '"a"', '"\x81\x00\x7f".b', '"\x00\x00\xc0\x3f\x00\x00\x00\x00\x00\x00\xf8\x3f".b', '"!!!!"'])
    "#{data}.%s(\"#{parts.join(pick(['', ' ']))}\"#{pick(['', '', '', '', '', '', '', ', offset: 1', ', offset: 1', ', offset: 2', ', offset: 2', ', offset: 99', ', offset: -1'])})"
  end
  kind('unpack_all') { value('unpacked').sub('%s', 'unpack') + pick(['', '', '', '', ' { |x| y << x }']) }
  kind('unpack_one') { value('unpacked').sub('%s', 'unpack1') }
  kind('formatted') { f, a = format_call; a.size == 1 && chance(0.4) && !a[0].match?(/\A[\[{n]/) ? "#{f} % #{a[0]}" : a[0].to_s.start_with?('{') ? "#{f} % #{a[0]}" : "#{f} % [#{a.join(', ')}]" }

  sigs <<~S
    .new: | string2 | string2 encoding:enc | capacity:small | string2 capacity:small
    .try_convert: string2 | any
    % : !formatted
    * : small | few
    + <=> == === eql? casecmp casecmp?: string2
    << : string2 | code
    concat prepend: string2* | string2
    concat: code string2
    append_as_bytes: string2* | byte string2 | byte
    =~: regexp | regexp | any
    [] slice slice!: idx | @2 idx len | @2 span | sub | regexp | regexp group
    []=: spot sub | @2 spot len sub | @2 spotspan sub | sub repl | regexp sub | regexp group sub
    -@ +@ ascii_only? b bytes bytesize chars chop chop! chr clear codepoints dedup dump dup empty? encoding freeze grapheme_clusters hash hex inspect intern length oct ord reverse reverse! size to_c to_f to_r to_s to_str to_sym undump valid_encoding?:
    succ succ! next next!:
    bit_get bit_set? bit_set bit_clear bit_flip: @2 bit | bit lsb_first:order
    bit_get bit_set bit_clear bit_flip: bit | bit lsb_first:order | @2 bit bitlen | bit bitlen lsb_first:order | @2 bitspan | bitspan lsb_first:order
    bit_put: @2 bit zeroone | bit zeroone lsb_first:order | @2 bit bitlen value | bit bitlen value lsb_first:order | bitspan value
    bit_count: | bit bitlen | bitspan | bit bitlen lsb_first:order | bitspan lsb_first:order
    bit_index: zeroone | zeroone bit | zeroone bit bitlen | zeroone bitspan | zeroone bit lsb_first:order
    bitwise_and bitwise_and! bitwise_or bitwise_or! bitwise_xor bitwise_xor!: same
    bitwise_not bitwise_not!:
    byteindex byterindex index rindex: @2 pat | pat idx
    byteslice: idx | idx len | span
    bytesplice: spot len sub | spotspan sub | spot len string2 spot len | spotspan string2 spotspan
    capitalize capitalize! downcase downcase! swapcase swapcase! upcase upcase!: @3 | fold | fold fold
    center ljust rjust: width | @2 width pad
    chomp chomp!: | eol
    count: set | set set
    crypt: salt
    delete delete!: set | set set
    delete_prefix delete_prefix!: affix
    delete_suffix delete_suffix!: suffix
    each_byte each_char each_codepoint each_grapheme_cluster: &map!
    each_line: &map! | eol &map! | eol chomp:bool &map! | chomp:bool &map!
    lines: | eol | eol chomp:bool | chomp:bool | &map
    encode encode!: | @2 enc | enc enc | enc invalid:how | enc invalid:how undef:how | enc undef:how replace:pad | xml:xml | enc xml:xml | universal_newline:bool | crlf_newline:bool
    force_encoding: enc
    end_with?: suffix | suffix suffix
    start_with?: affix | affix affix | regexp
    getbyte: idx
    gsub sub gsub! sub!: @2 regexp repl | sub repl | @2 regexp &match | pat table | sub &match
    gsub gsub!: regexp repl | sub repl | regexp &match | pat table | sub &match | regexp >.size
    include?: sub
    initialize: | string2 | string2 encoding:enc | string2 capacity:small
    initialize_copy replace: string2
    insert: spot sub
    lstrip lstrip! rstrip rstrip! strip strip!: | | set | set set
    match: regexp | regexp idx | sub | regexp &map
    match?: regexp | regexp idx | sub
    partition rpartition: pat
    scan: regexp | regexp | sub | regexp &match
    scrub scrub!: | pad | &map
    setbyte: spot byte
    split: | sep | regexp | sep limit | regexp limit | sep &map | nil_ limit
    squeeze squeeze!: | set | set set
    sum: | bits
    to_i: | radix
    tr tr! tr_s tr_s!: set set
    unicode_normalize unicode_normalize! unicode_normalized?: | form
    unpack: !unpack_all
    unpack1: !unpack_one
    upto: last &until | last flag &until | last >.first(4)
  S
  kind('few') { chance(0.9) ? rng.rand(0..4).to_s : pick(%w[-1 2**64 nil "2" 1.9 ToInt.new(2)]) }
  kind('code') { chance(0.88) ? pick(%w[65 233 0 127 128 255 26085 128512]) : pick(%w[-1 2**64 1114112 55296 nil 1.5]) }
  kind('group') { chance(0.85) ? pick(%w[0 1 2 -1 "first" :rest "n" 3]) : pick(%w[nil "zork" 1.9 2**64]) }
  kind('affix') { chance(0.85) ? pick(['"a"', '"he"', '"hello"', '""', '"  "', '"l"', '"\u00e9"', '"12"', '"\xe3"', '"one"', '"A"']) : k_str }
  kind('suffix') { chance(0.85) ? pick(['"o"', '"ld"', '"c"', '""', '"\n"', '"  "', '"\u00e9"', '"bc"', '"\x81"', '"x"', '"\u8a9e"']) : k_str }
  kind('nil_') { 'nil' }
  kind('bits') { chance(0.85) ? pick(%w[8 16 32 64 0 1 9]) : pick(%w[-1 nil 65 "8" 2**64 100]) }
  kind('last') { chance(0.88) ? pick(['"e"', '"bc"', '"11"', '"zz"', '"a"', '"zzz"', '"\u00e9"', '"b2"', '""']) : pick(['nil', '1', 'ToStr.new("c")', ':c']) }
  kind('flag') { pick(%w[true false nil]) }
  shape 'hash'
  # whether the interned string is the literal itself is up to the implementation
  no_identity! '-@', 'dedup'

  hand 'hash', <<~'C'
    "abc".hash == "abc".hash
    "abc".hash == "abd".hash
    "abc".hash == "abc".b.hash
    "\u00e9".hash == "\u00e9".b.hash
    {"a" => 1}["a".dup]
  C
  hand '==', <<~'C'
    "\u00e9" == "\u00e9".b
    "abc" == "abc".b
    "a" == :a
    "a" == ToStr.new("a")
    "a".eql?("a".b)
  C
  hand '+', <<~'C'
    "\u00e9" + "\xff".b
    ("a" + "b".b).encoding
    ("a".b + "\u00e9").encoding
    "a" + nil
    "a" + 1
  C
  hand '<<', <<~'C'
    r = "a".b; r << "\u00e9"; r.encoding
    r = +""; r << 233; r
    r = "".b; r << 256
    r = "\u00e9"; r << "\xff".b
    r = +"a"; r << r; r
    r = "a".freeze; r << "b"
    r = "ab".encode("US-ASCII"); r << 200; r.encoding
  C
  hand '*', <<~'C'
    "ab" * 3
    "ab" * 0
    "abc" * 2**62
    ("" * 2**62).size
    Str.new("a") * 2
  C
  hand '%', <<~'C'
    "%05.1f|%-5s|%+d" % [3.14159, "ab", 5]
    "%<a>d %{b}" % {a: 1, b: 2}
    "%d" % "0x1f"
    "%d" % nil
    "%s" % nil
    "%s %s" % [1]
    "%%" % []
    "%c%c" % [65, "BC"]
    "%x" % -255
    "%b" % -5
    "%.3s" % "\u00e9\u00e8abc"
    "%s" % [[1, 2]]
    "%d" % [[1]]
    "%{a}" % {}
  C
  hand 'gsub', <<~'C'
    "hello".gsub(/l/) { $&.upcase }
    "hello".gsub(/(?<x>l)/, '<\k<x>>')
    "hello".gsub(/x*/, "-")
    "hello".gsub("l", "L"); $~[0]
    "hello".gsub(/[el]/, "e" => 3, "l" => "*")
    "a.b".gsub(".", "-")
    "\u65e5\u672c".gsub(/(.)/) { "#{$1}#{$~.begin(0)}" }
    "abc".gsub(/b/, "\\\\")
    "hello".gsub(/l/).with_index.map { |x, i| [x, i] }
    r = +"ab"; r.gsub(/a/) { r << "x"; "z" }
    "ab\xff".gsub(/a/, "x")
    "path/to".gsub("/", "::")
  C
  hand 'gsub!', <<~'C'
    r = +"abc"; r.gsub!(/z/, "")
    r = +"abc"; r.gsub!(/b/) { r.clear; "q" }
    r = "abc".freeze; r.gsub!(/z/, "")
    r = +"aaa"; r.gsub!("a") { |x| y << x; "b" }; r
  C
  hand 'sub', <<~'C'
    "hello".sub(/l/) { |m| y << [m, $~.pre_match]; "L" }
    "hello".sub("l", '\0\0')
    "hello".sub(/(h)(e)/, '\2\1')
    "hello".sub(/z/, ""); $~
  C
  hand 'scan', <<~'C'
    "a1b2".scan(/([a-z])(\d)/)
    "a1b2".scan(/[a-z]/) { |x| y << [x, $~.end(0)] }
    "hello".scan(/x*/)
    "\u65e5\u672c\u8a9e".scan(/./)
    "abab".scan("ab")
    "abc".scan(/b/); $~[0]
  C
  hand 'split', <<~'C'
    " a  b c ".split
    " a  b c ".split(" ")
    "a,b,,".split(",")
    "a,b,,".split(",", -1)
    "abc".split("")
    "a1b2".split(/(\d)/)
    "a,b,c".split(",", 2)
    "".split(",")
    "".split(",", -1)
    "\u3042 \u3044".split
    "a b".split { |x| y << x }
    "abc".split(/x*/)
    " a b".split(/ /)
    "a\0b c".split
  C
  hand 'each_line', <<~'C'
    "a\nb\n\nc\n\n\nd".each_line("").to_a
    "a\nb".each_line(chomp: true).to_a
    "a\r\nb".each_line(chomp: true).to_a
    "axbx".each_line("x").to_a
    "a\nb".each_line(nil).to_a
  C
  hand 'inspect', <<~'C'
    "\u00e9\n\t\e\x01\u200b\u{1F600}".inspect
    "\#{a} \#$a \#@a #a".inspect
    "\xff\u00e9".inspect
    "\u00e9".b.inspect
    "\u0085\u00a0\ufeff\u{e000}\u0378".inspect
    "\x7f".inspect
  C
  hand 'dump', <<~'C'
    "\u00e9\n\#{a}\xff".dump
    "\u{1F600}".dump
    "\u00e9".b.dump
    "\u00e9".dump.undump
  C
  across 'dump', <<~'C'
    "\u00e9".encode("UTF-16LE").dump
  C
  hand 'succ', <<~'C'
    "az".succ
    "zz".succ
    "a9".succ
    "Zz".succ
    "-9".succ
    "1.9.9".succ
    "".succ
    "\xff".b.succ
    "<<koala>>".succ
    "***".succ
    "\u3093".succ
    "\u00ff".succ
  C
  hand 'upto', <<~'C'
    "a".upto("e").to_a
    "9".upto("11").to_a
    "25".upto("5").to_a
    "07".upto("11").to_a
    "a".upto("e", true).to_a
    "b".upto("a").to_a
    "a".upto("zz").to_a.size
  C
  hand 'upcase', <<~'C'
    "\u00df".upcase
    "\u01c6".capitalize
    "i".upcase(:turkic)
    "\ufb01".upcase
    "\u00e9".upcase(:ascii)
    "\u03a3\u03c2".downcase
    "\xff".upcase
  C
  hand 'downcase', <<~'C'
    "\u0130".downcase
    "\u00c9".downcase(:fold)
    "\u00df".downcase(:fold)
    "I".downcase(:turkic)
    "\u039f\u03a3".downcase
  C
  hand 'casecmp?', <<~'C'
    "\u00c9".casecmp?("\u00e9")
    "\u00c9".casecmp("\u00e9")
    "\u00df".casecmp?("ss")
    "a".casecmp?(1)
  C
  hand 'encode', <<~'C'
    "\u00e9".encode("US-ASCII")
    "\u00e9".encode("US-ASCII", undef: :replace)
    "\u00e9".encode("US-ASCII", fallback: {"\u00e9" => "e"})
    "\xff".b.encode("UTF-8")
    "<a&\"b\">".encode(xml: :attr)
    "<a&\"b\">".encode(xml: :text)
    "a\nb".encode(crlf_newline: true)
    "a\xffb".encode("UTF-8", invalid: :replace)
    "\u00e9".encode("US-ASCII", xml: :text)
  C
  across 'encode', <<~'C'
    "\u00e9".encode("ISO-8859-1").bytes
    "a\xffb".encode("UTF-16LE", invalid: :replace).bytes
    "\u00e9".encode("UTF-16").bytes
  C
  hand 'scrub', <<~'C'
    "a\xffb".scrub
    "a\xff\xfeb".scrub("?")
    "a\xe3\x81b".scrub { |x| y << x; "<" + x.unpack1("H*") + ">" }
    "a\xff".b.scrub
    "a\xffb".scrub("\xfe")
  C
  hand 'tr', <<~'C'
    "hello".tr("el", "ip")
    "hello".tr("a-y", "b-z")
    "hello".tr("^l", "*")
    "hello".tr("l", "")
    "h-e".tr("-", "_")
    "hello".tr("a-eo", "*-")
    "a\\b".tr("\\\\", "/")
    "\u65e5\u672c".tr("\u65e5", "x")
  C
  hand 'count', <<~'C'
    "hello world".count("lo", "o")
    "hello".count
    "h\\e^l".count("\\\\")
    "hello".count("a-z", "^l")
  C
  hand 'unicode_normalize', <<~'C'
    "e\u0301".unicode_normalize
    "\u00e9".unicode_normalize(:nfd).codepoints
    "\ufb01".unicode_normalize(:nfkc)
    "\uac00".unicode_normalize(:nfd).codepoints
    "a".b.unicode_normalize
  C
  hand '[]', <<~'C'
    "hello"[1, 3]
    "hello"[5]
    "hello"[5, 1]
    "hello"[6, 1]
    "hello"[/l(l)(o)/, 2]
    "hello"["zz"]
    "\u65e5\u672c"[1]
    "\u65e5\u672c"[-1..]
    "hello"[1..-2]
    Str.new("abc")[0, 1].class
    "hello"[/(?<q>l)/, :q]
  C
  hand '[]=', <<~'C'
    r = +"hello"; r[1..2] = ""; r
    r = +"hello"; r[/l(l)/, 1] = "L"; r
    r = +"hello"; r["zz"] = ""
    r = +"hello"; r[9] = ""
    r = +"hello"; r[5] = "!"; r
    r = +"hello"; r[-9, 2] = ""
    r = +"\u65e5\u672c"; r[0] = "a"; r
    r = +"abc"; r[/z/] = ""
    r = +"abc"; r[(7..)] = ""
  C
  hand 'unpack', <<~'C'
    "abc".unpack("C*")
    "\u00e9\u65e5".unpack("U*")
    "abc \0\0".unpack("A* ")
    "abc \0\0".unpack("Z*")
    "\xff\xff".unpack("s")
    "ab".unpack("N")
    "aaaa".unpack("m0")
    "a".unpack("m0")
    "abcdef".unpack("x2 a @0 a")
    "\x01\x02".unpack("n", offset: 5)
  C
  hand 'crypt', <<~'C'
    "secret".crypt("ab")
    "secret".crypt("a")
  C
  hand 'each_grapheme_cluster', <<~'C'
    "e\u0301\r\n\u{1F468}\u200d\u{1F469}\u{1F1FA}\u{1F1F8}\u{1F1E9}".each_grapheme_cluster.to_a
    "\u1100\u1161\u11a8a".each_grapheme_cluster.size
  C
  hand '=~', <<~'C'
    "hello" =~ /l(.)/; [$~.begin(0), $1]
    "hello" =~ "l"
    "hello" =~ nil
  C
  hand 'freeze', <<~'C'
    "a".freeze.frozen?
    "lit".frozen?
    r = "a".dup.freeze; r << "b"
    r = "a".freeze; (+r).frozen?
    r = "a".freeze; r.dup.frozen?
    r = "a".freeze; r.clone.frozen?
  C
  hand 'sum', <<~'C'
    "abc".sum
    "\xff\xff".sum(8)
    ("\xff" * 3000).sum
  C
  hand 'intern', <<~'C'
    "a b".intern
    "\xff".to_sym
    "abc".to_sym.equal?(:abc)
    "\u00e9".to_sym.encoding
    "a".to_sym.encoding
  C
  hand 'initialize', <<~'C'
    String.new.encoding
    String.new("").encoding
    String.new("a", encoding: "BINARY").encoding
    String.new("a", capacity: 100)
    r = +"a"; r.send(:initialize, "bc"); r
    String.new(1)
  C
end
