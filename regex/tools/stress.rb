# Writes stress lines, too large to commit: deep nesting, huge counts, backtracking that explodes without the
# match cache, and long subjects.
# Usage: ruby regex/tools/stress.rb OUT_FILE
hex = ->(s) { s.b.empty? ? '-' : s.b.unpack1('H*') }
out = []
add = ->(pat, sub, fl = '-') { out << "#{hex[pat]} #{fl} #{hex[sub]}" }

[10, 1000, 2000, 4094, 4095, 4096, 4097, 9000].each do |n|
  add['(' * n + 'a' + ')' * n, 'xa']
  add['(?:' * n + 'a' + ')' * n, 'xa']
  add['(?=' * n + 'a' + ')' * n, 'xa']
  add['(?!' * n + 'a' + ')' * n, 'xa']
  add['(?>' * n + 'a' + ')' * n, 'xa']
  add['(?i:' * n + 'a' + ')' * n, 'xA']
  add['(?~' * n + 'a' + ')' * n, 'xa']
  add['(?:a|' * n + 'b' + ')' * n, 'xb']
  add['(?:' * n + 'a' + ')?' * n, 'xa']
  add['(?:' * n + 'a' + ')*' * n, 'xa']
  add['(?:' * n + 'a' + '){1,2}' * n, 'xa'] if n < 100
  add['[' * n + 'a' + ']' * n, 'xa']
  add['[^' * n + 'a' + ']' * n, 'xa']
  add['a' + '{2}' * n, 'a' * 40] if n > 1000
  add['a' + '*' * n, 'aaa']
  add['a' + '+?' * n, 'aaa']
  add['(?i)' * n + 'a', 'xA']
  add['(' * n, 'a']
  add['[' * n, 'a']
  add['(?<=' * n + 'a' + ')' * n + 'b', 'ab']
  add['(?<a>' * n + 'x' + ')' * n + '\k<a>', 'xx']
  add['a|' * n + 'b', 'zb']
  add['(a)' * n, 'a' * n] if n <= 4096
  add['a?' * n + 'b', 'a' * 30 + 'b'] if n <= 1000
  add['\p{L}' * n, 'é' * n]
end
add['()' * 32_767, 'a']
add['()' * 32_768, 'a']
add['a{100000}', 'a' * 100_000]
add['a{100000}', 'a' * 99_999]
add['a{100001}', 'a']
add['(?:a{1000}){100}', 'a' * 100_000]
add['(?:a{0,1000}){0,1000}b', 'a' * 100]
add['(?:(?:(?:a{100}){100}){100}){100}', 'a' * 1000]
add['(?:(?:(?:a{1,100}){1,100}){1,100}){1,100}b', 'a' * 12]
add['(?:ab){100000}', 'ab' * 1000]
add['(?:a?){100000}', 'aaa']
add['(?:){100000,}', 'a']
add['(?:(?:){100000,}){100000,}', 'a']
add['.{100000}', 'é' * 1000]
add['.{50000,}', 'é' * 60_000]
add['(.){30000}', 'é' * 40_000]
add['a{0,100000}b', 'a' * 5000]
add['(a|b){0,50000}\z', 'ab' * 30_000]
add['x{,99999}{,99999}y', 'x' * 100]
# Runs CRuby answers in linear time.
%w[(a*)*b (a+)+b (a|a)*b (a|aa)+b (?:a*)*b (?:a|a|a)*b (.*)*b (.*?)*b (?:a?){25}a{25}b (\w+\s*)+: ^(([a-z])+.)+[A-Z]([a-z])+$ (?:.*,){12}P (x+x+)+y
   (?=(a+)+b)a (?!(?:a|a)*b)a (?>(?:a|a)*)b (?<=a)(?:a|a)*b (?:a+){2,5}b (?:(?:a|a)*c)*b (a|b|ab)*c ^(?:a+)+$ (?:a*?)*?b (?:a|a)*?b [ab]*[ab]*[ab]*[ab]*[ab]*c].each do |pat|
  ['a' * 30, 'a' * 2000, 'ab' * 1000, 'x' * 500, 'a,' * 300].each { |s| add[pat, s] }
end
# Back references and calls switch the cache off, so these stay short.
%w[(a*)*\1b (a|a)*\1b (?<n>a*)*\k<n>b (?:(a)|a)*(?(1)b|c) (a+)+\g<1>?b (?~(?:a|a)*b)c].each { |pat| [5, 12, 18].each { |n| add[pat, 'a' * n] } }
add['\((?:[^()]|\g<0>)*\)', '(' * 3000 + ')' * 3000]
add['\((?:[^()]|\g<0>)*\)', '(' * 20]
add['(?<p>\((?:[^()]++|\g<p>)*+\))', '(' * 500 + ')' * 500]
add['(?<p>a\g<p>?b)', 'a' * 5000 + 'b' * 5000]
add['a.*b', 'a' * 100_000]
add['.*', "é\n" * 50_000]
add['(.)*', 'é' * 50_000]
add['(?:(.)(.))*', 'é' * 50_001]
add['[^x]*x', 'y' * 100_000]
add['(?m:.*)z', 'y' * 100_000]
add['z', 'y' * 1_000_000]
add['ZZ', 'y' * 200_000, 'i']
add['ß', 's' * 100_001, 'i']
add['(?~z)', 'y' * 1000]
add['/\*(?~\*/)\*/', '/*' + 'y' * 1000 + '*/']
add['(?<!y)z', 'y' * 1000 + 'z']
add['\X*', "e\u0301" * 1000]
add['(?:\X)+?z', "e\u0301" * 1000]
add['\b\w+\b\z', 'word ' * 10_000]
File.write(ARGV.fetch(0), out.join("\n") + "\n")
puts "#{out.size} stress lines"
