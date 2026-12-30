# Writes corpus/cases.txt: hand-written patterns for each part of the dialect, by family.
# Usage: ruby regex/tools/cases.rb (from the worktree root)
hex = ->(s) { s.b.empty? ? '-' : s.b.unpack1('H*') }
out = []
add = lambda do |patterns, subjects, *flags|
  flags = [''] if flags.empty?
  patterns.each { |pt| subjects.each { |s| flags.each { |f| out << "#{hex[pt]} #{f.empty? ? '-' : f} #{hex[s]}" } } }
end

# Line and text anchors, and dot against newlines.
nl = ['', "\n", 'a', "a\n", "\na", "a\nb", "a\nb\n", "a\n\nb", "\n\n", "a\r\nb", "ab\ncd\n\n", "\u2028a", "\u0085"]
add[['^', '$', '^$', '\A', '\z', '\Z', '^a', 'a$', '^b', '\Ab', 'b\z', 'b\Z', 'a\Z', '.', '.*', '.+$', '^.*$', '(?m:.)*', '(?m).*b', 'a.b', '\n^', '$\n',
     '\n$', '\Z\n', '(?-m:.*)\z', '(?:^|,)b', '\G', '\Ga', 'a\G', '\G\z', '(?=^b)b', '(?<=^)b', '(?<=\n)b', '^*a', '$*a', '\b*a', '(?:^)+a', '.$.', '(?m:.$.)'], nl, '', 'm', 'x', 'mx']

# Shorthand classes and brackets, with the ASCII and Unicode switches.
chars = ['a', 'Z', '5', '_', ' ', "\t", "\v", "\u0085", "\u00a0", 'é', 'ß', '٣', 'あ', 'g', 'F', "\u200d", '-', "\u0301", '¼', '，', "\0", "\x7f", "\u2028", '😀', 'Ⅷ', '$', '＄']
kinds = %w[\w \W \d \D \s \S \h \H] + %w[alnum alpha ascii blank cntrl digit graph lower print punct space upper word xdigit].flat_map { |n| ["[[:#{n}:]]", "[[:^#{n}:]]", "[^[:#{n}:]]"] }
add[kinds + kinds.flat_map { |k| ["(?a:#{k})", "(?u:#{k})", "(?d:#{k})", "(?a)#{k}", "(?u)#{k}"] } + kinds.first(8).flat_map { |k| ["[#{k}]", "[^#{k}]", "(?a:[^#{k}])", "(?u:[#{k}])"] }, chars]
add[%w[\b \B a\b \ba \Ba \b. .\b \B. (?a:\b.) (?u:\b.) (?d:\b.) (?a)é\b (?u)é\b é\b é\B (?a:\B)é], ['a', 'é', 'aé', 'éa', ' é', 'é ', 'a b', '', 'あ い', "e\u0301x", '٣a', '-', '--']]

# Class algebra.
sets = ['[a-z&&[aeiou]]', '[a-z&&[^aeiou]]', '[^a-z&&[aeiou]]', '[a-z&&b-y&&c-x]', '[[a-c][x-z]]', '[^[a-c][x-z]]', '[a[^b]]', '[^a[^b]]', '[&&a]', '[a&&]', '[a&&&&b]', '[a&b]',
        '[a&&[]b]]', '[\w&&[^_]]', '[\w&&[^\d_]]', '[^\w&&\d]', '[\p{L}&&\p{Greek}]', '[\p{L}&&[^\p{Greek}]]', '[^\p{L}&&[^\p{Greek}]]', '[a-]', '[-a]', '[a-c-e]', '[a\-c]', '[--a]', '[!--]',
        '[]a]', '[^]a]', '[a]]', '[[a]', '[a-\d]', '[\d-a]', '[a-\x7a]', '[\x61-z]', '[é-ü]', '[あ-ん]', '[^あ-ん]', '[a-あ]', '[^a-あ]', '[\u3042-\u3093]', '[\u{61 62 3042}]', '[\n\t]', '[\b]', '[.]', '[$^]', '[a^]',
        '[^^]', '[\]]', '[\\\\]', '[z-a]', '[]', '[^]', '[a', '[a-', '[[:alpha:]', '[[:foo:]]', '[[:alpha]]', '[:alpha:]', '[[:alpha:][:digit:]]', '[[:^alpha:]&&[:ascii:]]', '[a-z&&[:upper:]]', '[\R]', '[\X]', '[\K]', '[\A]', '[\z]', '[\1]', '[\8]', '[\08]', '[\101]',
        '[\e\a\f\v\0]', '[\cA-\cC]', '[\C-a]', '[\M-a]', '[ a b ]', '[#a]', '[a#b]', '[(?:a)]', '[a|b]', '[*+?]', '[{}]']
add[sets, chars + ['b', 'x', 'e', 'c', '&', ']', '[', 'ü', 'ん', 'α', 'ω', '^', '\\', "\n", "\b", "\e", "\x01", ':', '#', '|', '{', '*', '.'], '', 'i']
add[['[ a ]b', '[ ]', '[a #]c', '[\ ]', '[[ a ][ b ]]+'], ['a', ' ', 'ab', 'a b', '#c', ' b'], '', 'x']

# Case folding, with characters that fold to several.
folds = ['ß', 'ẞ', 'ss', 'SS', 'sS', 'ſs', 'ſſ', 's', 'ſ', 'S', 'ﬁ', 'fi', 'FI', 'ﬃ', 'ffi', 'FFI', 'ﬀi', 'fﬁ', 'k', 'K', 'K', 'å', 'Å', 'Å', 'σ', 'ς', 'Σ', 'ΐ', "ι\u0308\u0301", "Ι\u0308\u0301", 'ı', 'i', 'I', 'İ', "i\u0307", 'ŉ', 'ʼn', 'ᾳ', 'αι', 'ᾼ', 'ω', 'Ω', 'Ω', 'ǆ', 'ǅ', 'Ǆ',
         'tt', 'straße', 'STRASSE', 'Strasse', 'maß', 'MASS', 'masse', 'assist', 'aßist', 'ﬅ', 'st', 'ﬆ', 'Ꭰ', 'ꭰ', 'ა', 'Ა']
add[folds.flat_map { |f| [f, "[#{f}]", "[^#{f}]", "#{f}+", "(#{f})\\1", "(?<=#{f})x", "x#{f}y", "(?:#{f}|q)z?", "\\A#{f}\\z", "#{f}{2}", "(?-i:#{f})", "(?>#{f})"] }, folds + ['ssx', 'ßx', 'xßy', 'xssy', 'ßß', 'ssss', 'sßs'], 'i']
add[folds.map { |f| "(?i:#{f})" }, folds]
# A look-behind steps back by folded characters, so its body can end before the start.
wide = ['ß', 'ss', 'ẞ', 'ﬁ', 'fi', 'ﬃ', 'ΐ', 'ᾳ', 'ŉ', 's', 'å', 'st']
add[wide.flat_map { |f| ["(?<=#{f})", "(?<!#{f})", "(?<=x#{f})", "(?<=#{f})(?=x|y|)", "(?<=[#{f}])", "(?<=(?<!q)#{f})", "(?<=#{f})\\K", "x|(?<=#{f})"] },
    wide.flat_map { |f| [f, "x#{f}", "#{f}x", "x#{f}y", "xx#{f}yy", "#{f}#{f}"] }, 'i']
add[['[a-z]', '[^a-z]', '[A-Z]+', '[k-l]', '[^k]', '[\p{Lu}]', '\p{Lu}', '\p{Ll}', '\P{Lu}', '[^\p{Lu}]', '[[:upper:]]', '[[:lower:]]', '[[:^upper:]]', '(?a:[[:upper:]])', '(?a)[k]', '(?a)k', '(?a)\w', '\w', '[\w]', '[\W]', '[^\W]', '[s&&\w]', '[ß&&ß]', '[a-zß]', '[^a-zß]', '[ﬀ-ﬆ]', '[ß-ÿ]'],
    folds + %w[a Z q é É], 'i', '']

# Repetition.
reps = %w[* + ? *? +? ?? *+ ++ ?+ {2} {2}? {2}+ {2,} {2,}? {2,}+ {,2} {,2}? {,2}+ {1,2} {1,2}? {1,2}+ {0} {0}? {0,0} {1} {1}? {0,} {,} {} {a} {1 {1, {1,a} {2,1} {2}{3} {2}{3}? ** +* ?* *? ?? +?? *?* {2}* *{2} {1,2}{2} ++? *+* ?+? {0}* {3}{0,1} {100000} {100001} {0,100000} {99999999999} {2}{2}{2}]
add[reps.flat_map { |r| ["a#{r}", "ab#{r}", "(?:ab)#{r}", "(a)#{r}", "(a|b)#{r}", "[ab]#{r}c", ".#{r}b", "^a#{r}$", "(?:a#{r})#{r}", "x#{r}a"] }, ['', 'a', 'aa', 'ab', 'aaa', 'abab', 'aab', 'aabb', 'aaaaaaaa', 'a{2}', 'a{,}', 'a{1', 'abc', 'xa', 'xxa', 'bbb']]
add[['*', '+a', '?', '{2}', '{,2}', 'a|*', '(*)', '(?:+)', '(?=*)', '^*', '\b+', '(?=a)*', '(?=a)+a', '(?!a)*a', '(?<=a)*b', '(?#x)*', 'a(?#x)*', '(?i)*', '(?i:)*', '()*', '()+', '(|a)+', '(a|)+', '(a?)*', '(a*)*', '(a*)+', '(a*?)*b', '(?:a*)*b', '(?:a?){3}', '(a?){3}', '(?:|a)*?b', '(a|b|)*c', '((a)|b)*', '((a)|(b))*', '(?:(a)|(b))*', '(?:(a)|b)*\1', '(a\1?){3}', '(?:a|ab)(?:c|bcd)(d*)'],
    ['', 'a', 'b', 'aa', 'ab', 'ba', 'aab', 'abcd', 'aabbc', 'aaaa', 'c']]

# Groups, back references and names.
names = ['(a)(b)?\2', '(a)(b)?\1', '(a)\2', '\1(a)', '(\1a)', '(\1a|b)+', '(a)\k<1>', "(a)\\k'1'", '(a)\k<-1>', '(a)(b)\k<-2>', '(a)\k<+1>', '(a)\k<0>', '(a)\k<2>', '\k<1>', '\k<a>', '(?<a>x)\k<a>', "(?'a'x)\\k'a'", '(?<a>x)\1', '(?<a>x)(y)', '(?<a>x)(y)\k<a>', '(?<a>x)(y)\2',
         '(?<a>x)|(?<a>y)', '(?<a>x)(?<a>y)\k<a>', '(?:(?<a>x)|(?<a>y))\k<a>', '(?<a>x)(?<b>y)(?<a>z)?\k<a>', '(?<a>.)(?<a>.)\k<a>', '(?<>x)', '(?<1a>x)', '(?<a b>x)', '(?<a-b>x)', '(?<é>x)\k<é>', '(?<A>x)\k<a>', '(?<a>x', '(?<a', '(?<', '(?<a>x)\k<b>', '(?<a>x)\k<a', '\k<', '\k', '\kx', '(?<_>x)', '(?<a!>x)', '(?<!a>x)', '(?P<a>x)', '(?<a>x)\k<a+0>', '(?<a>x)\k<a-1>', '(?<a>x)\k<a+1>',
         '(a)(b)(c)(d)(e)(f)(g)(h)(i)(j)\10', '(a)\10', '(a)\11', '\8', '\9', '(a)\18', '\08', '\012', '\0', '\377', '\400', '(x)(y)\1\2', '(x)(y)\2\1', '(?<n>x){0}\g<n>', '(?<n>x){0}(y)\g<n>']
add[names, ['', 'x', 'xx', 'xy', 'xyx', 'xyy', 'yy', 'aa', 'ab', 'aba', 'abb', 'abab', 'xyxy', 'xyyx', 'xyzz', 'xyz', 'a', 'aab', 'abcdefghijj', "a\t", "a\b", '8', '9', 'baa', 'éxx', 'xxx'], '', 'i']
add[['(a)\1', '(?<x>a)\k<x>', '(é)\1', '(ß)\1', '(.)\1', '(.+)\1', '(?i:(a))\1', '(a)(?i:\1)', '(ab*)\1'], ['aA', 'Aa', 'éÉ', 'ßss', 'ssß', 'SSß', 'abAB', 'abbABB', 'aa'], 'i', '']

# Calls and recursion.
calls = ['(?<p>\((?:[^()]|\g<p>)*\))', '\((?:[^()]|\g<0>)*\)', '(\((?:[^()]|\g<1>)*\))', '(?<a>.|(?:(?<b>.)\g<a>\k<b+0>))\z', '\A(?<a>|.|(?:(?<b>.)\g<a>\k<b+0>))\z', '(a)\g<1>', '(a)\g<-1>', '\g<+1>(a)', '\g<1>(a)', '(a|b\g<1>c)', '(a\g<1>)', '(a\g<1>?b)', '(?<x>\g<x>)', '(?<x>a|\g<x>b)', '(?<x>a\g<y>|b)(?<y>c\g<x>|d)',
         '(?<x>a)(?<x>b)\g<x>', '\g<x>', '\g<9>', '\g<0>', 'a\g<0>?b', '(?:a\g<0>|b)', '\g<', '\g', '\gx', '\g<a', "(a)\\g'1'", '(?i:(a))\g<1>', '(?<x>a){0}\g<x>+', '(?<x>(a)|b)\g<x>', '(a)(?<x>b)\g<1>', '(?<=\g<1>)(a)', '(?<!\g<x>)(?<x>b)', '(a*)\g<1>*b', '(?:(a)|b\g<1>){2}', '(?=\g<1>)(ab?)', '((?i)a\g<2>)(b)',
         '(?<e>\g<t>(?:\+\g<t>)*){0}(?<t>\g<f>(?:\*\g<f>)*){0}(?<f>\d+|\(\g<e>\)){0}\A\g<e>\z', '(?<n>a\g<n>b|c)', '(?>a\g<0>?b)', '(x\g<2>)(y\g<3>)(z)', '(?<a>a)\g<a>{2}', '(\g<2>)(a)\1', '(?~\g<1>)(ab)']
add[calls, ['', '()', '(())', '(()', '(a(b)c)', 'abba', 'abcba', 'racecar', 'aa', 'aaa', 'ab', 'aabb', 'aabbb', 'aaabbb', 'bac', 'bbacc', 'acb', 'acac', 'd', 'aad', '1+2*3', '1+(2*3)', '(1+2)*3', '1+', 'aacbb', 'c', 'ba', 'xyzyzz', 'aA', 'abab', 'zzab'], '', 'i']

# Absence, conditions, atomic groups and look-around.
look = ['(?~ab)', '(?~)', '(?~|ab)', '/\*(?~\*/)\*/', '\A(?~abc)\z', '(?~a|b)c', '(?~a+)b', '(?~\n)', '(?~(?~a))', '(?~^a)', '(?~a$)', '(?~ab)+', '(?~ab){2}', '(?~a)?b', '((?~ab))\1', '(?>(?~ab))b', '(?=(?~ab))a', '(?~é)', 'x(?~yz)yz', '(?~ab)(?~cd)', '(?~.)', '(?~.)a', '(?~a*)', '(?~\b)', '(?i:(?~AB))',
        '(a)?(?(1)b|c)', '(a)?(?(1)b)', '(?:(a)|b)(?(1)c|d)', '(?<n>a)?(?(<n>)b|c)', "(?<n>a)?(?('n')b|c)", '(?<n>a)?(?(1)b|c)', '(?(1)a|b)', '(?(2)a|b)(c)', '(a)?(?(1)b|c|d)', '(?(a)b|c)', '(?(1', '(?(1)', '(?()a|b)', '(a)(?(1)|b)', '(a)?(?(1)(b)|(c))', '((a)?(?(2)b|c))+', '(a)?(?(1)b|c)*', '(?(-1)a)', '(a)(?(01)b|c)', '(?<n>a)?(?(<m>)b)',
        '(?>a*)a', '(?>a|ab)c', '(?>a+?)b', 'a*+a', 'a++b', '(?>(a)|b)\1', '(?>a(?>b*)b)', '(?=a)', '(?=(a))\1', '(?!a)', '(?!(a))\1', '(?!a).', '(?=a)b', '(?!)', '(?=)', '(?=a*)a', '(?=(a+))a*b\1', '(?!(?!a))a', '(?=a|b)[^a]',
        '(?<=a)b', '(?<!a)b', '(?<=ab|c)d', '(?<!ab|c)d', '(?<=a|bc|def)x', '(?<=(?:a|bc))x', '(?<=(a|bc))x', '(?<=a+)b', '(?<=a{2})b', '(?<=a{1,2})b', '(?<=a?)b', '(?<=(a))b', '(?<!(a))b', '(?<!(?:a))b', '(?<=(?=a)a)b', '(?<=(?!b)a)b', '(?<=(?<=a)b)c', '(?<!(?<!a)b)c', '(?<=^a)b', '(?<=a$)\n', '(?<=\ba)b', '(?<=\Aa)b', '(?<=\z)', '(?<=\Z)', '(?<=\G)a', '(?<=.)b', '(?<=\X)b', '(?<=\R)b',
        '(?<=é)x', '(?<=あ|é)x', '(?<=a\Kb)c', '(?<=(?>a))b', '(?<=(?i)a)b', '(?<=(?i:a))b', '(?<=\w)b', '(?<=[ab])b', '(?<=)a', '(?<!)a', '(?<=(?~a))b', '(?<=a\1)(b)', '(?<=a|)b', '(?<=|a)b', '(?<!|a)b', '(?<=a(?:b|c))d', '(?<=a(?:b|cd))e', '(?<=(?:a|b)(?:c|d))e', '(?<=a{0})b', '(?<=(?(1)a|b))c', '(?<=a*)b', '(?<=\p{L})b', '(?<=\k<x>)(?<x>a)', '(?<!\ba)b']
texts = ['', 'a', 'b', 'ab', 'abc', 'aab', 'aabb', 'ba', 'bb', 'cd', 'abd', 'abdc', 'cab', 'xab', 'ac', 'bd', 'bc', 'aaab', "a\nb", '/* a */ b */', '/**/', '/* a', 'éx', 'あx', 'defx', 'bcx', 'xaayz', 'éé', 'abab', 'acd', 'acde', 'ace', 'bce', "a\n", "\r\nb", 'aé', 'c']
add[look, texts, '', 'i', 'm']

# \K \R \X and grapheme clusters.
marks = ['a\Kb', '(a\Kb)', '(?:a\K)+', 'a(?=b\K)', '(?<=a\K)b', '\Ka', 'a\K', '(a)\K\1', '\R', '\R+', '\R{2}', '(\R)\R', '\A\R\z', '[^\n]\R', '\X', '\A\X\z', '\X\X', '\X{2}', '\X+?b', '(\X)(\X)', '(?m:\X)', '(?i:\X)', '\X*\z', '\A\X{3}\z', '(?a)\X', '\r\R', '\R\n', '\X\n']
clusters = ["e\u0301", "e\u0301\u0302x", "\u{1f1ef}\u{1f1f5}\u{1f1fa}", "\u{1f468}\u200d\u{1f469}\u200d\u{1f467}", "\u{1f44d}\u{1f3fd}", "\u1100\u1161\u11a8", "\uac00\u11a8", "\uac01\u11a8", "\u0915\u094d\u0937", "\u0915\u094d\u200d\u0937\u093f", "\u0e01\u0e33", "\u0600a", "\r\n", "\n\r", "\r", "\n\n", "\r\n\r\n", "\v", "\f", "\u0085", "\u2028\u2029", "\u200d", "\u0301", 'ab', 'aab', 'aaab', 'ba', '', "a\r\nb", "\u0001\u0301", "\u{1f1ef}a", "\u0d4e\u0d15"]
add[marks, clusters, '', 'm', 'i']

# Properties.
props = %w[Alpha alpha ALPHA Al-pha Al_pha L Lu Ll Lt Lm Lo M Mn N Nd Nl No P Pc Pd Ps Pe S Sm Sc Z Zs Zl C Cc Cf Cn Co Cs Any Assigned ASCII Letter Uppercase_Letter Uppercase Lowercase White_Space Greek Script=Greek Latin Han Hiragana Katakana Cyrillic Arabic Hebrew Thai Hangul Common Inherited Zyyy Emoji Extended_Pictographic Age=6.0 Age=18.0 In_Basic_Latin InBasicLatin Grapheme_Cluster_Break=Extend ID_Start XID_Continue Alphabetic Word Alnum Digit XDigit Punct Space Blank Cntrl Graph Print Upper Lower Dash Math Hex_Digit Foo Lx]
add[props.flat_map { |n| ["\\p{#{n}}", "\\P{#{n}}", "\\p{^#{n}}", "\\P{^#{n}}", "[\\p{#{n}}]", "[^\\p{#{n}}]"] }, ['a', 'A', 'é', 'あ', 'Σ', '1', ' ', "\n", '😀', "\u{10ffff}", 'ǅ', '漢', "\u0301", 'я', "\u0378", '-', '_']]
add[['\p', '\p{', '\p{}', '\p{L', '\pL', '\p{ L }', '\p{L}}', '\p{^}', '\p{^^L}', '\p{L|N}', '\p{L(}', '[\p{L]', '\P', '\Px', "\\p{L\u00e9}", '\p{Alpha }', '\p{-Alpha}'], ['a', 'L', 'p{', 'p', '}', 'a}', '1', 'pL', 'P', 'x']]

# Option groups.
opts = ['(?i)a', 'a(?i)b', 'a(?i)b|c', '(?i:a)b', '(?i-i:a)', '(?-i)a', '(?-i:a)b', '(?mi)a.b', '(?m-i:a.)b', '(?x) a b # c', '(?x: a b )c d', '(?-x: a)b', '(?i', '(?i-', '(?i-m', '(?q)', '(?s)a', '(?a-a)', '(?-a)', '(?au)\w', '(?ua)\w', '(?-)a', '(?)a', '(?:)a', '(?^i)a', '(?ii)a', '(?i)(?-i)a', '((?i)a)b', '(?i)a(?-i)b', '(a(?i)b)c|d', '(?i)?a', 'x(?i)*', '(?l)a', '(?i;a)', '(?i m)', '(?d-i:a)', '(?i:(?-i:a)b)c', '(?i)[a-c&&b]', '(?:(?i)a|b)c', '(?i:a|b)|c', 'a|(?i)b|c', 'a|(?i)b', '(?imx-imx:a)', '(?--i:a)', '(?i--m:a)']
add[opts, %w[a A ab AB aB Ab abc ABC aBC abC c C b B é bc BC Bc d D] + ['', "a\nb", ' ab', 'a b', 'abc d', 'xa'], '', 'i', 'x']

# Extended mode.
xs = [' a b ', "a # note\nb", "a#\nb", 'a\ b', 'a[ ]b', 'a[ #]b', '\#', 'a {2}', 'a{ 2}', 'a{2 }', "a\n+", 'a +', '(? :a)', '( ?:a)', '( a )', '(?# a ) b', "# only", "#", "(?x-x: a ) b", 'a\#b', 'a\  b', "a\tb", "a\vb", "a\u00a0b", "a\u2028b", '\x 61', '\u{ 61 62 }', '[a b]+', "a#(\nb", "a # )\n(b)", '(a # x)', "(?x)a # b\n(?-x) c", '\ ', "a\\\nb", 'a | b', '(?<n> a )\k<n>', '\k< n>', 'a * *', 'a ? ?', 'a ++', "(?x: # c\n a)#b", '^ a $', "a#é\nb"]
add[xs, ['', 'a', 'b', 'ab', 'a b', 'aa', 'aab', '#', 'a#b', ' ', "a\nb", "a\vb", "a\u00a0b", "a\u2028b", ' a ', ' c', 'a c', ' c#b', 'a{2 }', 'a{ 2}', 'a # note', 'a |', 'aaa', 'a#(', ' a'], 'x', '']

# Escapes, good and bad.
escapes = ['\a', '\b', '\e', '\f', '\n', '\r', '\t', '\v', '\0', '\00', '\000', '\0000', '\1', '\12', '\123', '\1234', '\177', '\200', '\303\251', '\303', '\x', '\x4', '\x41', '\x411', '\xg', '\xc3\xa9', '\xc3', '\xC3\251', '\xff', '\x{41}', '\u', '\u00', '\u0041', '\u00e9', '\ud800', '\u{', '\u{}', '\u{41}', '\u{41 42}', '\u{41,42}', '\u{110000}', '\u{d800}', '\u{0000041}', '\u{41', '\u{ 41}', '\u{41 }', "\\u{41\t42}", '\c', '\ca', '\cA', '\c?', '\c\\', '\c\\M-a', '\C-a', '\C-', '\C', '\Ca', '\M-a', '\M-', '\M', '\Ma', '\M-\C-a', '\C-\M-a', '\M-\ca', '\cé', '\M-é',
           '\\', '\q', '\y', '\i', '\j', '\l', '\o', '\o{101}', '\E', '\Q', '\Qa+\E', '\N', '\N{A}', '\L', '\U', '\V', '\F', '\C-é', '\é', '\あ', '\/', '\-', '\ ', '\!', '\"', "\\'", '\`', '\<', '\>', '\<a\>', '\@', '\%', '\&', '\~', '\=', '\:', '\;', '\,', '\.', '\(', '\)', '\[', '\]', '\{', '\}', '\|', '\*', '\+', '\?', '\^', '\$', '\#', '\\\\', "\\\n", '\_', '\x20', '\x00', "a\0b", '\7', '\78', '\81', '\779', '\M-\x41', '\c\x41', '\xE3\x81\x82', '\xE3\x81', '\xE3\u3042', '\u3042\xE3\x81\x82', 'é\xE9', 'é\xC3\xA9', '(?u)\xE9', '\xC3é']
add[escapes + escapes.map { |e| "[#{e}]" } + escapes.map { |e| "(#{e})+" }, ['', 'A', "\a", "\b", "\e", "\0", "\n", "\t", "\v", "\x01", "\x7f", 'S', 'S4', 'é', 'あ', 'AB', "\n8", 'q', 'e', '\\', '-', ' ', 'a', '(', ']', '{', '#', '8', "a\0b", "\x1f", 'Qa+E', 'x4', 'o{101}', 'E', 'N', 'M', '1', "\u0001a", '/', "\\\n"]]

# Malformed patterns.
bad = ['(', ')', '(a', 'a)', '()', '(()', '())', '(?', '(?a', '(?z)', '(?=', '(?=a', '(?!', '(?>', '(?~', '(?<=', '(?<!a', '(?#', '(?#a', '(?#a)', '(?#\))', '(?#(a)', '(?:', '|', '||', 'a|', '|a', '(|)', 'a||b', '{', '}', '{}', 'a{', 'a}', 'a{,', 'a{,5', 'a{1,2', 'a{1,2}{', '{1}', '[[', ']]', ']', '[]]', '[[]]', '[^', '[^^', '[a-b-c]', '[b-a]', '[a--]', '[[:^:]]', '[[:', '[[:]]', '[[:alpha:', '[[=a=]]', '[[.a.]]', "\xff", "a\xe3", "(\xe3)", "[\xff]", "\\\xff", "#\xff", "(?#\xff)", "a\xc0\x80", "\xed\xa0\x80", 'é', '(é', '(?<é', '(?<a>)(?<a>)', '(?<a>(?<a>x))', '(?', '(?@a)', '(?&a)', '(?|a|b)', '(?R)', '(?1)', '(*FAIL)', '(?C)', '(?{a})', '\G+', '\K+', '(?<n>a)\g<m>', '\\', 'a\\']
add[bad, ['', 'a', '()', 'ab', '{', 'a{', 'a{,', '[', ']', '|', 'é', '}', ')'], '', 'x', 'i']

# Subjects that are not valid UTF-8, and characters at every length.
add[['a', '.', '', '\w', '[^a]', 'é', '\xff', '\X', '(?m:.)', '(?!)', '\p{Any}'], ["\xff", "a\xff", "\xe3\x81", "é\xc3", "\xc0\x80", "\xed\xa0\x80", "\xf4\x90\x80\x80", "\xf8", "\x80", 'ok', "\u{10ffff}", "\u07ff\u0800\uffff\u{10000}"]]
add[['\u{7f}', '\u{80}', '\u{7ff}', '\u{800}', '\u{ffff}', '\u{10000}', '\u{10ffff}', '[\u{80}-\u{7ff}]', '[^\u{80}-\u{7ff}]', '[\u{10000}-\u{10ffff}]', '.{3}', '(.)(.)', '(?<=.)\z', '(?<=.{2})\z', '(?<!.{2})\z'], ["\x7f", "\u0080", "\u07ff", "\u0800", "\uffff", "\u{10000}", "\u{10ffff}", "\u07ff\u0800\u{10000}", "a\u{10ffff}"]]

# What the search hints look at: literals, folded literals, byte sets and both ends.
hints = ['abc', 'x*abc', '.*abc', '.{2}abc', '.?abc', '(?:a|b)abc', 'abc.*xyz', 'abc$', '^abc', 'abc\z', 'abc\Z', '.*\z', 'a.*\z', '[ab]c\z', '.{3}\z', '.{3}\Z', '\Aabc', '(?m).*abc', '(?m).*?abc', '^.*abc', '(?=abc)a', '(?=.*abc)', '(?!abc)a', '(?!x).*c', '(?<=ab)c', '(?<=x).*', '[xyz]', '[^a]', '\d+', '\w+\d', '(?:ab)+c', '(abc)\1', '(?:abc|abd)', '(?:abc|xbc)', 'a+b+c+', 'a{3}b', '(?:abc){2}', 'é.*é', 'いう', '(.*)c\1', '(.*)\1', '.*(?:a|b)$', 'c|bc|abc', '\n.*c', '.*\n', '(?:.*a)?c', 'a(?=b)', '(?>a*)c', '\babc\b', 'ss.*', 'k+', 'abcdefghijklmnopqrstuvwxyz0123456789', '(?:abcdefghijklmnopqrstuvwxyz)?0']
long = 'z' * 50
add[hints, ['', 'abc', 'xxabc', 'ab', "x\nabc\n", "abc\nxyz", 'ABC', 'xABCx', 'abcabc', 'abdabc', long + 'abc', long, "#{long}\n#{long}abc\n", 'éaé', 'あいう', 'aaab', 'cab', "abc\n", "abc\n\n", 'aabbcc', 'c', "ab\nc", 'ß', 'xſſ', 'K', "\u212a", 'abcdefghijklmnopqrstuvwxyz0123456789', "#{'é' * 20}abc", "#{'é' * 20}ss"], '', 'i', 'm']

File.write('regex/corpus/cases.txt', out.uniq.join("\n") + "\n")
puts "#{out.uniq.size} cases"
