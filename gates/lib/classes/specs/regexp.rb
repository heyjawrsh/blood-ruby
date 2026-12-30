ClassSpec.define 'Regexp' do
  many 'match', '.new', 'inspect', '=~'
  kind('regexp') do
    chance(0.6) ? k_regexp : pick(['//', '/a/', '/a/i', '/a/mix', '/\//', '/a#{1}b/', '/\u00e9/', '/\xff/n', '/a/n', '/a/u', '/(?<x>a)(?<y>b)?/', '/(?i:a)b/', '/[a&&b]/', 'Regexp.new("a\nb")', 'Regexp.new("a/b")', 'Regexp.new("")', 'Regexp.new("a", true)', 'Regexp.new("a", timeout: 3.0)', '/\n\t/', '/#/x', 'Regexp.union("a.b", /c/i)', '/(?<é>a)/'])
  end
  recv { value('regexp') }
  kind('subject') { chance(0.9) ? k_subject : pick(['nil', ':hello', '1', 'ToStr.new("hello")', '"\xff"', '"a".b', 'Object.new']) }
  kind('pos') { chance(0.88) ? rng.rand(-6..7).to_s : pick(%w[nil 1.9 "1" 2**64 ToInt.new(1)]) }
  kind('source') { chance(0.85) ? pick(['"a+"', '"(?<n>x)"', '""', '"a|b"', '"\\\\d+"', '"[a-z]"', '"\u00e9"', '"a/b"', '"a b"', '"^$"', '"\n"', '"\\\\u00e9"']) : pick(['"("', '"[a"', '"a**"', '"*"', '"\\\\"', '"(?<n"', '"a{2,1}"', '"[b-a]"', '"\\\\k<z>"', '"(?z)"', 'nil', '1', 'ToStr.new("a")', ':a', '"\xff"', '"\\\\p{Nope}"', '"(?<=a+)b"']) }
  kind('flags') { chance(0.85) ? pick(['0', '1', '2', '4', '5', 'Regexp::IGNORECASE', 'Regexp::MULTILINE | Regexp::EXTENDED', 'true', 'false', 'nil', '"i"', '"mix"', '""', '16', '32']) : pick(['"z"', '"ii"', ':i', '64', '2**64', '1.5', '[]']) }
  kind('seconds') { pick(%w[1.0 5 nil 0 -1 "1" 0.5]) }
  kind('raw') { chance(0.9) ? pick([k_text, k_text, '"a.b*c"', '"[x] {y}"', '"\n\t a-b"', '"\u00e9."', '""', '"#$^|()?+\\\\"', '"\f\v\r"', '"\0"', '"\xff."']) : pick(['nil', ':"a.b"', '1', 'ToStr.new("a.b")']) }
  kind('part') { chance(0.88) ? pick([k_regexp, '"a.b"', '"x"', '/a/i', ':sym', '"\u00e9"', '//']) : pick(['nil', '1', '["a"]', 'ToStr.new("q")', '"\xff"']) }
  kind('group') { pick(%w[0 1 2 -1 9 nil "first" :rest "zork"]) }
  sigs <<~S
    .new .compile: @3 source | @2 source flags | regexp | regexp flags | source timeout:seconds | source flags timeout:seconds
    .escape .quote: raw
    .last_match: | group
    .linear_time?: regexp | source | source flags | any
    .timeout:
    .timeout=: seconds
    .try_convert: regexp | any
    .union: part* | part | parts | part part
    == eql?: regexp | regexp | any
    === =~: subject
    casefold? encoding fixed_encoding? hash inspect named_captures names options source timeout to_s:
    ~ :
    match: subject | subject pos | subject &map
    match?: subject | subject pos
    initialize: source | source flags | regexp
    initialize_copy: regexp
  S
  makes 'Regexp'
  kind('parts') { "[#{Array.new(rng.rand(0..3)) { value('part') }.join(', ')}]" }
  shape 'hash'
  # each run would set a limit for the calls after it
  only_by_hand '.timeout=', '.timeout', '.last_match'

  hand '.timeout', <<~'C'
    Regexp.timeout
    Regexp.timeout(1)
  C
  hand '.timeout=', <<~C
    begin; Regexp.timeout = 3; Regexp.timeout; ensure; Regexp.timeout = nil; end
    begin; Regexp.timeout = 0.5r; Regexp.timeout; ensure; Regexp.timeout = nil; end
    begin; Regexp.timeout = 0; ensure; Regexp.timeout = nil; end
    begin; Regexp.timeout = -1; ensure; Regexp.timeout = nil; end
    begin; Regexp.timeout = "1"; ensure; Regexp.timeout = nil; end
    begin; Regexp.timeout = 3; /a/.timeout; ensure; Regexp.timeout = nil; end
  C
  hand '.last_match', <<~C
    "hello" =~ /l(l)(?<z>o)/; Regexp.last_match
    "hello" =~ /(l)(l)/; Regexp.last_match(1)
    "hello" =~ /(l)(l)/; Regexp.last_match(9)
    "hello" =~ /(?<n>l)/; Regexp.last_match(:n)
    "hello" =~ /(?<n>l)/; Regexp.last_match("zork")
    "hello" =~ /z/; Regexp.last_match
    "hello" =~ /z/; Regexp.last_match(1)
    Regexp.last_match
    "hello" =~ /l/; [1].each { "x" =~ /x/ }; $~[0]
    "hello" =~ /l/; $~ = nil; $&
  C
  hand 'hash', <<~'C'
    /a/.hash == /a/.hash
    /a/.hash == /a/i.hash
    {/a/ => 1}[/a/]
  C
  hand 'to_s', <<~'C'
    /a/mix.to_s
    /(?i)a/.to_s
    /(?i:a)/.to_s
    /ab+/ix.to_s
    /\//.to_s
    Regexp.new("/").to_s
    /(?-mix:a)/.to_s
    /#{/a/i}b/.source
  C
  hand 'inspect', <<~'C'
    Regexp.new("/").inspect
    /\//.inspect
    /a/n.inspect
    Regexp.new("\n").inspect
    /\xff/n.inspect
    Regexp.new("a\u00e9").inspect
    Regexp.allocate.inspect
  C
  hand '~', <<~'C'
    $_ = "hello"; r = ~/l+/; [r, $~[0]]
    $_ = nil; ~/a/
  C
  hand '=~', <<~'C'
    /(?<w>l+)/ =~ "hello"; w
    /(?<w>z)/ =~ "hello"; w
    /a/ =~ nil
    /a/ =~ :cat
  C
  hand '===', <<~'C'
    case "hello"; when /^h/; 1; end
    /a/ === nil
    /a/ === :cat
    /a/ === 5
  C
  hand 'match', <<~'C'
    /l/.match("hello", 3).begin(0)
    /l/.match("hello", -1)
    /l/.match(nil)
    /a/.match("b") { 1 }
    /a/.match("cat") { |m| y << m[0]; 5 }
    /(.)(.)?/.match("a").to_a
    /a/.match
  C
  hand '.union', <<~'C'
    Regexp.union
    Regexp.union("a.b", "c")
    Regexp.union(/a/i, /b/m)
    Regexp.union([/a/, "b"])
    Regexp.union("\u00e9", "\xff".b)
    Regexp.union(/a/)
    Regexp.union("a").encoding
  C
  hand '.new', <<~'C'
    Regexp.new("a", "i")
    Regexp.new("a", "zz")
    Regexp.new(/a/i)
    Regexp.new(/a/, true)
    Regexp.new("(")
    Regexp.new("[")
    Regexp.new("a", timeout: -1)
    Regexp.new("a", 1).options
    Regexp.new("a").frozen?
    /a/.frozen?
  C
  hand 'initialize', <<~'C'
    /a/.send(:initialize, "b")
    r = Regexp.allocate; r.source
    Regexp.new
    Regexp.allocate == Regexp.allocate
  C
  hand 'named_captures', <<~'C'
    /(?<a>.)(?<b>.)(?<a>.)/.named_captures
    /(.)/.named_captures
  C
  hand 'match?', <<~'C'
    "x" =~ /x/; /l/.match?("hello"); $~[0]
  C
  hand '.linear_time?', <<~'C'
    Regexp.linear_time?(/a+/)
    Regexp.linear_time?(/(a)\1/)
    Regexp.linear_time?("(?=a)")
    Regexp.linear_time?(/(?<!a)b/)
    Regexp.linear_time?("(")
  C
end

ClassSpec.define 'MatchData' do
  # only pairs that match
  kind('match') { re, s = pick(Matching::PAIRS.reject { it[0] == '/z/' }); chance(0.8) ? "#{re}.match(#{s})" : pick(["#{s}.match(#{re})", "(#{s} =~ #{re}; $~)"]) }
  recv { value('match') }
  recv_for('integer_at') { pick(['/(\d+)-(\d+)(x)?/.match("on 2024-05")', '/(?<y>\d+)-(?<m>\w+)/.match("12-ab")', '/(\h+)/.match("0xff")', '/(.*)/.match("0b11")', '/(.*)/.match("1_000")', '/(.*)/.match("")', '/(.+)/.match(" 12 ")', '/(.+)/.match("99999999999999999999")', '/(\S+)/.match("-017")']) }
  recv_for('begin end offset bytebegin byteend byteoffset match match_length') { re, s = pick(Matching::PAIRS.select { it[0].match?(/\((?!\?[^<]|\?<[!=])/) }); "#{re}.match(#{s})" }
  kind('group') { chance(0.86) ? pick(%w[0 0 0 1 1 1 1 2 2 "first" :rest :y "n"]) : pick(%w[nil 9 -9 "zork" :zork 1.9 ToInt.new(0) 2**64 []]) }
  kind('ref') { chance(0.8) ? pick(%w[0 1 2 -1 3 (0..1) (1..) (..-2) "first" :y]) : pick(%w[nil 9 "zork" 1.9 (5..9) (-9..1) 2**64]) }
  kind('len') { pick(%w[1 2 0 -1 nil 5]) }
  kind('other') { chance(0.85) ? value('match') : k_any }
  kind('keys') { chance(0.85) ? pick(['nil', '[:first]', '[:first, :rest]', '[:y, :m]', '[:zork]', '[]', '["first"]', '[:n]']) : k_any }
  kind('radix') { chance(0.85) ? pick(%w[2 8 10 16 36 0]) : pick(%w[1 37 nil "10" -2]) }
  sigs <<~S
    == eql?: other
    []: ref | ref len | group
    begin end offset bytebegin byteend byteoffset match match_length: group
    integer_at: group | group radix
    captures deconstruct hash inspect length names post_match pre_match regexp size string to_a to_s:
    named_captures: | symbolize_names:bool
    deconstruct_keys: keys
    values_at: ref* | group group
    initialize_copy: other
  S
  shape 'hash'

  hand 'hash', <<~'C'
    /a/.match("a").hash == /a/.match("a").hash
    /a/.match("a").hash == /b/.match("b").hash
  C
  hand 'string', <<~'C'
    "abc".match(/b/).string.frozen?
    s = +"abc"; m = s.match(/b/); s << "d"; m.string
  C
  hand 'inspect', <<~'C'
    /(a)(b)?/.match("ac").inspect
    /(?<n>a)(?<z>b)?/.match("ac").inspect
    MatchData.allocate.inspect
  C
  hand '[]', <<~'C'
    /(?<n>a)/.match("a")[:n]
    /(?<n>a)/.match("a")[:m]
    /(a)/.match("a")["n"]
    /(.)(.)(.)/.match("abc")[1, 2]
    /(.)(.)(.)/.match("abc")[1..]
    /(.)/.match("a")[5]
  C
  hand 'begin', <<~'C'
    /\u672c(.)/.match("\u65e5\u672c\u8a9e").begin(1)
    /\u672c(.)/.match("\u65e5\u672c\u8a9e").byteoffset(1)
    /(a)(b)?/.match("a").begin(2)
    /a/.match("a").begin(1)
  C
  hand 'pre_match', <<~'C'
    "hello world" =~ /o w/; [$`, $', $&, $+]
  C
  hand 'values_at', <<~'C'
    /(.)(.)(.)/.match("abc").values_at(0, 2, -1)
    /(?<a>.)(?<b>.)/.match("xy").values_at(:a, "b")
    /(.)(.)/.match("xy").values_at(1..5)
  C
  hand 'deconstruct_keys', <<~'C'
    case /(?<a>.)(?<b>.)/.match("xy"); in {a:, b:}; [a, b]; end
    case /(.)(.)/.match("xy"); in [a, b]; [a, b]; end
  C
  hand 'named_captures', <<~'C'
    /(?<a>x)|(?<a>y)/.match("y").named_captures
    /(?<a>.)/.match("y").named_captures(symbolize_names: true)
    /(?<a>.)/.match("y").named_captures(zork: true)
  C
end
