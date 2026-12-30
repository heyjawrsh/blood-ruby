# Compares grapheme clusters with CRuby: strings from its own tests, every code point, every
# sequence of up to four break classes, and random text with invalid bytes.
# Usage: ruby regex/tools/graphemes.rb RUBY_SOURCE SEED (from the worktree root)
require 'prism'
require 'tempfile'
src, seed = ARGV
abort "needs CRuby 4.1.0, this is #{RUBY_VERSION}" unless RUBY_VERSION == '4.1.0'
R = Random.new(seed.to_i)
def pick(a) = a[R.rand(a.size)]

$all = $same = 0
def compare(name, lines)
  file = Tempfile.new('graphemes')
  lines.each { |e, s| file.puts "#{e} #{s.empty? ? '-' : s.unpack1('H*')}" }
  file.close
  want = IO.popen([RbConfig.ruby, '-W0', File.join(__dir__, 'graphemes_reference.rb')], in: file.path, &:readlines)
  got = IO.popen(['dist/regex-probe', '--graphemes'], in: file.path, &:readlines)
  count = File.foreach(file.path).count
  abort "#{name}: #{count} lines, CRuby gave #{want.size}, the probe #{got.size}" unless [want.size, got.size].uniq == [count]
  bad = want.each_index.reject { |i| want[i] == got[i] }
  puts "#{name}: #{count - bad.size}/#{count}"
  input = File.readlines(file.path) if bad.any?
  bad.first(10).each { |i| puts "  #{input[i].chomp}: CRuby #{want[i].chomp}, probe #{got[i].chomp}" }
  $all += count
  $same += count - bad.size
end

def utf8(strings) = strings.lazy.map { |s| ['utf8', s] }

# CRuby ships no GraphemeBreakTest.txt; its tests expect it to be downloaded.
class Strings < Prism::Visitor
  attr_reader :found

  def initialize
    @found = []
    super
  end

  def visit_string_node(node)
    @found << node.unescaped
    super
  end
end
v = Strings.new
files = %w[test/ruby/test_string.rb test/ruby/test_regexp.rb test/ruby/enc/test_emoji.rb]
files += Dir.glob('spec/ruby/core/string/**/*grapheme*', base: src)
files.each { |f| Prism.parse_file(File.join(src, f)).value.accept(v) }
compare 'strings in CRuby tests', v.found.uniq.flat_map { |s| %w[utf8 ascii binary].map { |e| [e, s] } }

points = [*0..0xd7ff, *0xe000..0x10ffff].map { |c| [c].pack('U') }
compare 'every code point', utf8(points)
compare 'every code point after a and before U+0301', utf8(points.lazy.map { |c| "a#{c}\u0301" })
compare 'every code point after ZWJ and before a virama', utf8(points.lazy.map { |c| "\u{1f600}\u200d#{c}\u094d\u0915" })

# One class for each combination of the three properties the rules read, plus CR, LF and ASCII.
props = %w[Control Extend L LV LVT Prepend SpacingMark T V ZWJ Regional_Indicator].map { |x| "Grapheme_Cluster_Break=#{x}" }
props += %w[InCB=Linker InCB=Extend InCB=Consonant Extended_Pictographic ASCII]
res = props.filter_map { |x| Regexp.new("\\p{#{x}}") rescue nil }
puts "properties CRuby knows: #{res.size} of #{props.size}"
groups = points.group_by { |c| [c == "\r", c == "\n", *res.map { |re| re.match?(c) }] }.values
one = groups.map(&:first)
two = groups.flat_map { |g| [g.first, g[g.size / 2], g.last].uniq }
puts "#{groups.size} classes: #{one.map { |c| 'U+%04X' % c.ord }.join(' ')}"
compare 'pairs, up to three of each class', utf8(two.product(two).lazy.map(&:join))
compare 'triples, up to three of each class', utf8(two.product(two, two).lazy.map(&:join))
compare 'fours, one of each class', utf8(one.product(one, one, one).lazy.map(&:join))

emoji = ["\u{1f468}", "\u{1f469}", "\u{1f466}", "\u{1f3fd}", "\u{1f3ff}", "\ufe0f", "\ufe0e", "\u200d", "\u200d", "\u2764", "\u{1f48b}", "\u{1f3f4}", "\u{e0067}", "\u{e007f}", '1', "\u20e3", "\u{1f1ef}", "\u{1f1f5}", "\u{1f1fa}"]
indic = ["\u0915", "\u0937", "\u094d", "\u093c", "\u093f", "\u200d", "\u200c", "\u0995", "\u09cd", "\u0d15", "\u0d4d", "\u0d4e", "\u0e33", "\u0f0b", "\u1039", "\u1000", "\u0600", 'a']
hangul = ["\u1100", "\u115f", "\ua960", "\u1161", "\ud7b0", "\u11a8", "\ud7cb", "\uac00", "\uac01", "\ud788", "\ud7a3", "\u0301", 'a']
other = ["\r", "\n", "\r\n", "\u0085", "\u2028", "\0", ' ', 'z', "\u0301", "\u00ad", "\u200b", "\u0903", "\u{11f02}", 'é', '漢', "\u{10ffff}", "\u0378"]
junk = ["\xff", "\xfe", "\x80", "\xbf", "\xc0", "\xc3", "\xe3", "\xe3\x81", "\xf0\x9f", "\xf0\x9f\x91", "\xed\xa0\x80", "\xf4\x90\x80\x80", "\xe0\xa4", "\xcc"].map(&:b)
{ 'emoji' => emoji, 'Indic' => indic, 'Hangul' => hangul, 'mixed' => emoji + indic + hangul + other }.each do |name, set|
  compare "random #{name}", utf8(Array.new(200_000) { Array.new(R.rand(1..12)) { pick(set) }.join })
end
mix = (emoji + indic + hangul + other).map(&:b) + junk * 3 + two.map(&:b)
broken = Array.new(400_000) do
  s = Array.new(R.rand(0..10)) { pick(mix) }.join.b
  R.rand(4) == 0 ? s[0, R.rand(s.size + 1)] : s
end
%w[utf8 ascii binary].each { |e| compare "random with invalid bytes, #{e}", broken.lazy.map { |s| [e, s] } }
compare 'random bytes', Array.new(300_000) { [pick(%w[utf8 utf8 utf8 ascii binary]), R.bytes(R.rand(0..16))] }

n = 50_000
compare 'long runs', utf8([*one, "\u200d\u{1f600}", "\u0301\u200d\u{1f600}", "\u094d\u0915", "\u{1f1ef}\u{1f1f5}", "\r\n", "\xe3".b, "\xff".b].flat_map { |c| [c * n, "\u{1f600}".b + (c * n).b, "\u0915".b + (c * n).b + 'x', (c * n).b + "\xe3\x81".b] })
puts "agree on #{$same} of #{$all}"
exit 1 if $same != $all
