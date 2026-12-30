# Checks what the line probe cannot reach: other encodings, offsets, matching in place and
# searching backwards. Patterns come from corpus files, the rest is random.
# Usage: ruby regex/tools/modes.rb SEED COUNT FILE... (from the worktree root)
require 'strscan'
require 'tempfile'
seed, count, *files = ARGV
rng = Random.new(seed.to_i)
pool = files.flat_map { |f| File.readlines(f, chomp: true) }
bytes = ->(h) { h == '-' ? ''.b : [h].pack('H*') }
hex = ->(s) { s.empty? ? '-' : s.unpack1('H*') }
encs = { 'u' => Encoding::UTF_8, 'a' => Encoding::US_ASCII, 'b' => Encoding::BINARY }
extra = ["\xff".b, 'é'.b, "\n".b, 'a'.b, 'あ'.b, ' '.b, ''.b, 'ab'.b, 'ß'.b]

lines = Array.new(count.to_i) do
  pt, fl, sub = pool[rng.rand(pool.size)].split
  sub = bytes[sub] + extra[rng.rand(extra.size)] + bytes[pool[rng.rand(pool.size)].split[2]][0, 12]
  sub = sub[0, 200]
  fl = fl.delete('-') + ['', '', '', '', 'f', 'n'][rng.rand(6)]
  pe = 'uuuab'[rng.rand(5)]
  se = 'uuuab'[rng.rand(5)]
  [pt, fl.empty? ? '-' : fl, hex[sub], pe, se, 'smr'[rng.rand(3)], rng.rand(sub.size + 2)].join(' ')
end

# Offsets that Ruby's own methods refuse, such as one inside a character, are left out.
kept = []
want = []
lines.each do |l|
  pt, fl, sub, pe, se, mode, at = l.split
  at = at.to_i
  opt = { 'i' => 1, 'x' => 2, 'm' => 4, 'f' => 16, 'n' => 32 }.sum { |c, v| fl.include?(c) ? v : 0 }
  str = bytes[sub].force_encoding(encs[se])
  next if at > str.bytesize || (str.valid_encoding? && at < str.bytesize && !(str.byteslice(at..).valid_encoding? && str.byteslice(0, at).valid_encoding?))
  answer = begin
    re = Regexp.new(bytes[pt].force_encoding(encs[pe]), opt)
    begin
      found =
        case mode
        when 's' then str.byteindex(re, at) && $~
        when 'r' then str.byterindex(re, at) && $~
        else
          ss = StringScanner.new(str, fixed_anchor: true)
          ss.pos = at
          n = ss.match?(re)
          n && [at, at + n]
        end
      if !found then 'N'
      elsif found.is_a?(Array) then "M #{found.join(' ')}"
      else 'M ' + (0...found.size).map { |i| a, b = found.byteoffset(i); a ? "#{a} #{b}" : '-' }.join(' ')
      end
    rescue StandardError
      'X'
    end
  rescue StandardError
    'E'
  end
  kept << l
  want << answer
end

file = Tempfile.new('modes')
file.write(kept.join("\n") + "\n")
file.close
got = IO.popen(['dist/regex-probe', '--modes'], in: file.path, &:readlines).map(&:chomp)
bad = kept.each_index.reject do |i|
  g = got[i]
  g = g.split.first(3).join(' ') if g && kept[i].split[5] == 'm' && g.start_with?('M')
  # Where \K moved the start, the scanner only tells the end.
  g == want[i] || (g&.start_with?('M') && kept[i].split[5] == 'm' && want[i].split[2] == g.split[2])
end
bad.first(30).each do |i|
  pt, fl, sub, *rest = kept[i].split
  puts "  #{bytes[pt].dup.force_encoding('UTF-8').inspect} #{fl} on #{bytes[sub].dup.force_encoding('UTF-8').inspect} #{rest.join(' ')}: CRuby #{want[i]}, probe #{got[i].inspect}"
end
puts "agree on #{kept.size - bad.size} of #{kept.size}"
puts want.map { |w| w[0] }.tally.inspect
exit 1 if bad.any?
