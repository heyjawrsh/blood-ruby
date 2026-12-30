ClassSpec.define 'Symbol' do
  kind('symbol') do
    chance(0.45) ? ":#{k_word}" : pick([':abc', ':Abc', ':ABC', ':a', ':""', ':"a b"', ':"\u00e9t\u00e9"', ':"\u00c9COLE"', ':"stra\u00dfe"', ':"\u65e5\u672c"', ':"a\u{1F600}"', ':"9a"', ':[]', ':[]=', ':+',
                                               ':-@', ':!', ':foo=', ':foo?', ':foo!', ':@iv', ':@@cv', ':$g', ':"foo=="', ':"\n"', ':"a\"b"', ':nil', ':"A9"', ':zz', ':az9', ':"\0"', ':"@"', ':"1"', ':<=>', ':"&&"',
                                               ':"\u01c6"', ':"\u0130"', '"abc".b.to_sym', '"\xe9".b.to_sym'])
  end
  recv { value('symbol') }
  kind('other') { chance(0.65) ? value('symbol') : pick(['"abc"', 'nil', '1', 'ToStr.new("a")', ':abc', '"ABC"', 'Object.new', 'String']) }
  kind('idx') { chance(0.85) ? rng.rand(-6..7).to_s : pick(%w[1.9 ToInt.new(1) nil 2**64 :a -2**64]) }
  kind('len') { chance(0.88) ? rng.rand(-1..6).to_s : pick(%w[ToInt.new(2) 2**62 1.5 nil "1"]) }
  kind('re') { pick(['/b/', '/[a-c]+/', '/(?<n>.)c/', '/(a)(b)?/i', '/\A\w/', '/x*/', '/\u00e9/', '/z/', '/$/']) }
  kind('sub') { pick(['"b"', '"bc"', '""', '"\u00e9"', '"x"', 'ToStr.new("b")', '"a"', ':b']) }
  kind('fold') { pick(%w[:ascii :ascii :turkic :lithuanian :fold :nope nil "ascii" 1]) }
  kind('pre') { pick(['"a"', '"ab"', '""', '"c"', '"C"', '/a/', '/[A-Z]/', '"\u00e9"', 'nil', ':a', 'ToStr.new("a")', '"z"']) }

  sigs <<~S
    <=> == === casecmp casecmp?: other
    =~: re
    match match?: re | re idx | sub | re &map
    [] slice: idx | idx len | range | sub | re | re idx
    capitalize swapcase upcase downcase: | | fold | fold fold
    start_with? end_with?: pre* | pre
    empty? encoding id2name inspect intern length name next size succ to_s to_sym:
    to_proc: | >.call("abc") | >.call(1,2) | >.call | >.arity | >.parameters | >.lambda? | >.inspect
  S
  # there are thousands of symbols, others in each implementation
  only_by_hand '.all_symbols'
  hand '.all_symbols', <<~C
    Symbol.all_symbols.class
    Symbol.all_symbols.include?(:to_s)
    Symbol.all_symbols.first.class
    :gate_made_this_one; Symbol.all_symbols.include?(:gate_made_this_one)
  C
  hand '<=>', <<~'C'
    :a <=> :b
    :b <=> :a
    :a <=> :ab
    :a <=> "a"
    :"\u00e9" <=> :z
  C
  hand 'to_proc', <<~C
    [1, 2].map(&:to_s)
    :upcase.to_proc.call("a")
    :+.to_proc.call(1, 2)
    :nope.to_proc.call(1)
    :to_s.to_proc == :to_s.to_proc
    [[1, 2]].map(&:first)
    :then.to_proc.call(1) { |x| y << x; 5 }
  C
  hand 'name', <<~'C'
    :a.name.frozen?
    :a.name.equal?(:a.name)
    :a.to_s.frozen?
    :a.to_s.equal?(:a.to_s)
  C
  hand 'match', <<~C
    r = :hello; r.match(/l(l)/); [$~[0], $1, $`]
    r = :hello; r.match(/zz/); $~
    :hello.match("l+")
    :hello.match(/l/, 3).begin(0)
    :hello.match(nil)
  C
  hand 'match?', 'r = :hello; "x" =~ /x/; r.match?(/l/); $~[0]'
  hand '=~', 'r = :hello; r =~ /l(.)/; $1' "\n" ':abc =~ "b"' "\n" ':abc =~ nil'
  hand '[]', 'r = :hello; r[/l(.)/, 1]; $1' "\n" ':hello[/(?<n>l)/, "n"]' "\n" ':hello[/(?<n>l)/, "m"]' "\n" ':hello[/(l)/, 2]'
end
