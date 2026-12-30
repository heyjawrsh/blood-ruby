$stdin.each_line do |l|
  enc, hex = l.split
  s = (hex == '-' ? +'' : [hex].pack('H*')).force_encoding({ 'utf8' => 'UTF-8', 'ascii' => 'US-ASCII', 'binary' => 'BINARY' }.fetch(enc))
  c = s.grapheme_clusters.map { |g| g.unpack1('H*') }
  puts c.empty? ? '-' : c.join(' ')
end
