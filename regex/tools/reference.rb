$stdin.each_line do |l|
  hp, fl, hs = l.split
  dec = ->(h) { (h == '-' ? '' : [h].pack('H*')).force_encoding('UTF-8') }
  opt = 0
  opt |= Regexp::IGNORECASE if fl.include?('i')
  opt |= Regexp::MULTILINE if fl.include?('m')
  opt |= Regexp::EXTENDED if fl.include?('x')
  re = begin Regexp.new(dec.(hp), opt) rescue (puts 'E'; next) end
  m = begin re.match(dec.(hs)) rescue (puts 'X'; next) end
  puts(m ? 'M ' + (0...m.size).map { |i| a, b = m.byteoffset(i); a ? "#{a} #{b}" : '-' }.join(' ') : 'N')
end
