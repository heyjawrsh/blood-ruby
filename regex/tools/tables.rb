# Writes corpus files that check every property and every case fold against CRuby. They are large,
# so they are made on demand and not committed.
# Usage: ruby regex/tools/tables.rb RUBY_SOURCE OUT_DIR
src, out = ARGV
hex = ->(s) { s.empty? ? '-' : s.unpack1('H*') }

all = ((0..0xd7ff).to_a + (0xe000..0x10ffff).to_a).pack('U*')
header = File.read(File.join(src, 'enc/unicode/18.0.0/name2ctype.h'))
list = header.scan(/\[sizeof\("([^"]+)"\)\]/).flatten.uniq
File.open(File.join(out, 'props.txt'), 'w') do |f|
  list.each do |name|
    re = begin
      Regexp.new("\\p{#{name}}+")
    rescue RegexpError
      f.puts "#{hex["\\p{#{name}}"]} - -"
      next
    end
    inside = +''
    outside = +''
    all.scan(re) do |run|
      inside << run[0] << run[-1]
      a = run[0].ord - 1
      b = run[-1].ord + 1
      [a, b].each { |c| outside << c if c >= 0 && c <= 0x10ffff && !(0xd800..0xdfff).cover?(c) }
    end
    f.puts "#{hex["\\A\\p{#{name}}*\\z"]} - #{hex[inside]}"
    f.puts "#{hex["\\A[^\\p{#{name}}]*\\z"]} - #{hex[outside]}"
  end
  puts "#{list.size} properties"
end

classes = Hash.new { |h, k| h[k] = [] }
all.each_char { |c| classes[c.downcase(:fold)] << c if c.downcase(:fold) != c || c.upcase != c }
File.open(File.join(out, 'folds.txt'), 'w') do |f|
  classes.each do |fold, chars|
    set = [fold, *chars].uniq
    set.product(set).each do |a, b|
      f.puts "#{hex[Regexp.escape(a)]} i #{hex[b]}"
      f.puts "#{hex["[#{Regexp.escape(a)}]"]} i #{hex[b]}"
      f.puts "#{hex["x#{Regexp.escape(a)}y+"]} i #{hex["x#{b}yY"]}"
      f.puts "#{hex["(#{a})\\1"]} i #{hex[a + b]}"
      f.puts "#{hex["(?<=#{a})z"]} i #{hex["#{b}z"]}"
      f.puts "#{hex["[^#{a}]"]} i #{hex[b]}"
      f.puts "#{hex["(?a:[#{a}])|(?i:\\u{#{a.codepoints.map { |c| c.to_s(16) }.join(' ')}})"]} i #{hex[b]}"
    end
  end
  puts "#{classes.size} fold classes"
end
