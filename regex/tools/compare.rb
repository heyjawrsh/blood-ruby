# Runs corpus files through CRuby and through the probe and reports where they differ.
# Usage: ruby regex/tools/compare.rb [--all] [--limit SECONDS] FILE... (from the worktree root)
# With --limit CRuby gives up on a line after that long; if the probe ran out of steps on the
# same line, the line is counted apart, as neither has an answer.
all = ARGV.delete('--all')
limit = (i = ARGV.index('--limit')) ? ARGV.slice!(i, 2).last.to_f : nil
ruby = RbConfig.ruby
abort "needs CRuby 4.1.0, this is #{RUBY_VERSION}" unless RUBY_VERSION == '4.1.0'
reference = [ruby, '-W0', File.join(__dir__, 'reference.rb')]
reference = [ruby, '-W0', '-e', "Regexp.timeout = #{limit}; load ARGV.shift", reference.last] if limit
show = ->(h) { h == '-' ? '""' : [h].pack('H*').force_encoding('UTF-8').inspect }
total = same = endless = 0
ARGV.each do |file|
  lines = File.readlines(file, chomp: true)
  want = IO.popen(reference, in: file, &:readlines)
  got = IO.popen(['dist/regex-probe'], in: file, &:readlines)
  warn "#{file}: #{lines.size} lines, CRuby gave #{want.size}, the probe #{got.size}" if want.size != lines.size || got.size != lines.size
  bad = lines.each_index.reject { |i| want[i] == got[i] }
  slow = limit ? bad.select { |i| want[i] == "X\n" && got[i] == "B\n" } : []
  bad -= slow
  total += lines.size - slow.size
  endless += slow.size
  same += lines.size - slow.size - bad.size
  puts "#{File.basename(file)}: #{lines.size - slow.size - bad.size}/#{lines.size - slow.size}"
  (all ? bad : bad.first(25)).each do |i|
    p1, f, s = lines[i].split
    puts "  #{i + 1}: #{show[p1]} #{f} on #{show[s]}: CRuby #{want[i]&.chomp.inspect}, probe #{got[i]&.chomp.inspect}"
  end
end
puts "agree on #{same} of #{total}#{", and neither finished #{endless}" if endless > 0}"
exit 1 if same != total
