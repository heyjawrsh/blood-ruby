# Runs corpus files through CRuby and through the probe and reports where they differ.
# Usage: ruby regex/tools/compare.rb [--all] FILE... (from the worktree root)
all = ARGV.delete('--all')
ruby = RbConfig.ruby
abort "needs CRuby 4.1.0, this is #{RUBY_VERSION}" unless RUBY_VERSION == '4.1.0'
show = ->(h) { h == '-' ? '""' : [h].pack('H*').force_encoding('UTF-8').inspect }
total = same = 0
ARGV.each do |file|
  lines = File.readlines(file, chomp: true)
  want = IO.popen([ruby, '-W0', File.join(__dir__, 'reference.rb')], in: file, &:readlines)
  got = IO.popen(['dist/regex-probe'], in: file, &:readlines)
  warn "#{file}: #{lines.size} lines, CRuby gave #{want.size}, the probe #{got.size}" if want.size != lines.size || got.size != lines.size
  bad = lines.each_index.reject { |i| want[i] == got[i] }
  total += lines.size
  same += lines.size - bad.size
  puts "#{File.basename(file)}: #{lines.size - bad.size}/#{lines.size}"
  (all ? bad : bad.first(25)).each do |i|
    p1, f, s = lines[i].split
    puts "  #{i + 1}: #{show[p1]} #{f} on #{show[s]}: CRuby #{want[i]&.chomp.inspect}, probe #{got[i]&.chomp.inspect}"
  end
end
puts "agree on #{same} of #{total}"
exit 1 if same != total
