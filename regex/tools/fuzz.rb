# Writes random patterns and subjects as corpus lines, the same ones for the same seed.
# Usage: ruby regex/tools/fuzz.rb SEED COUNT [plain|wide|case|calls|broken|splice] [FILE...]
# `splice` cuts patterns from the corpus files apart and joins the pieces.
seed, count, mode, *files = ARGV
mode ||= 'plain'
R = Random.new(seed.to_i)
def pick(*a) = a[R.rand(a.size)]

if mode == 'splice'
  pool = files.flat_map { |f| File.readlines(f, chomp: true) }.map(&:split)
  bytes = ->(h) { h == '-' ? ''.b : [h].pack('H*') }
  cut = ->(s) { a, b = [R.rand(s.size + 1), R.rand(s.size + 1)].minmax; s.byteslice(a...b) }
  count.to_i.times do
    pat = Array.new(R.rand(2..4)) { pt = bytes[pool[R.rand(pool.size)][0]]; R.rand(2) == 0 ? pt : cut[pt] }.join[0, 300]
    pat = "(?:#{pat})#{pick('*', '+', '?', '{2}', '')}".b if R.rand(3) == 0
    _, fl, sub = pool[R.rand(pool.size)]
    sub = (bytes[sub] + bytes[pool[R.rand(pool.size)][2]])[0, 60]
    fl = [fl, fl, 'i', 'x', 'm', 'imx'][R.rand(6)]
    puts "#{pat.empty? ? '-' : pat.unpack1('H*')} #{fl} #{sub.empty? ? '-' : sub.unpack1('H*')}"
  end
  exit
end

LETTERS = {
  'plain' => %w[a b c A 0 1 _ - .], 'calls' => %w[a b c ( )], 'broken' => %w[a b],
  'wide' => ['a', 'é', 'あ', 'ß', 'Σ', '٣', "\u200d", '😀', '1', ' ', "\u0301", "\u1100", "\u1161", "\u{1f1ef}", "\u{1f1f5}"],
  'case' => ['s', 'S', 'ß', 'ẞ', 'ſ', 'ﬁ', 'f', 'i', 'I', 'ı', 'K', 'k', 'Å', 'å', 'ΐ', 'ι', "\u0308", "\u0301", 'ﬃ', 'σ', 'ς', 'Σ', 't', 'ŉ', 'ʼ', 'n', 'ǰ', 'j', "\u030c", 'ᾳ', 'α', 'ᾼ'],
}.fetch(mode)

def lit = pick(*LETTERS).then { |c| '.()'.include?(c) ? "\\#{c}" : c }

def cclass(depth = 0)
  body = Array.new(R.rand(1..4)) do
    case R.rand(14)
    when 0..5 then lit
    when 6 then "#{pick('a', '0', 'A')}-#{pick('z', '9', 'Z', 'é', 'あ')}"
    when 7 then pick('\\w', '\\W', '\\d', '\\D', '\\s', '\\S', '\\h', '\\H')
    when 8 then "[:#{pick('^', '')}#{pick('alpha', 'digit', 'upper', 'lower', 'space', 'punct', 'word', 'alnum', 'graph', 'print', 'xdigit', 'cntrl', 'blank', 'ascii')}:]"
    when 9 then depth < 3 ? cclass(depth + 1) : 'x'
    when 10 then '&&'
    when 11 then "\\#{pick('p', 'P')}{#{pick('^', '')}#{pick('Alpha', 'Lu', 'Ll', 'Greek', 'Han', 'L', 'N', 'Any', 'ASCII', 'Upper')}}"
    when 12 then '-'
    else pick('\\n', '\\t', '\\x41', '\\u00e9', '\\101', '\\-', '\\]', '^')
    end
  end.join
  "[#{pick('', '', '^')}#{body}]"
end

def quant
  q = pick('*', '+', '?', '{2}', '{1,2}', '{0,2}', '{,2}', '{2,}', '{0}', '{1}', '{3,5}')
  q + pick('', '', '', '?', '+')
end

$groups = 0
$names = []
def atom(depth, mode)
  k = R.rand(depth > 0 ? 34 : 18)
  case k
  when 0..7 then lit
  when 8, 9 then cclass
  when 10 then '.'
  when 11 then pick('\\w', '\\W', '\\d', '\\D', '\\s', '\\S', '\\h', '\\H')
  when 12 then pick('^', '$', '\\A', '\\z', '\\Z', '\\b', '\\B', '\\G')
  when 13 then pick('\\R', '\\X', '\\K', '\\n', '\\t', '\\x61', '\\u3042', '\\u{61 62}', '\\141')
  when 14 then "\\#{pick('p', 'P')}{#{pick('Alpha', 'Lu', 'Greek', 'Han', 'Digit', 'Space')}}"
  when 15, 16
    if $names.any? && R.rand(2) == 0 then "\\k<#{pick(*$names)}#{pick('', '', '', '+0', '-1')}>"
    elsif $groups > 0 then "\\#{R.rand(1..$groups)}"
    else lit
    end
  when 17
    if mode == 'calls' then $names.any? ? "\\g<#{pick(*$names)}>" : "\\g<#{R.rand(0..$groups + 1)}>"
    else lit
    end
  when 18..20 then $groups += 1; "(#{alt(depth - 1, mode)})"
  when 21, 22 then "(?:#{alt(depth - 1, mode)})"
  when 23
    n = pick('n', 'm', 'x')
    $names << n unless $names.include?(n)
    "(?<#{n}>#{alt(depth - 1, mode)})"
  when 24 then "(?=#{alt(depth - 1, mode)})"
  when 25 then "(?!#{alt(depth - 1, mode)})"
  when 26 then "(?<=#{alt(depth - 1, mode)})"
  when 27 then "(?<!#{alt(depth - 1, mode)})"
  when 28 then "(?>#{alt(depth - 1, mode)})"
  when 29 then "(?~#{alt(depth - 1, mode)})"
  when 30 then "(?#{pick('i', 'm', 'x', '-i', 'i-m', 'a', 'u', 'd', 'mi', 'ai')}:#{alt(depth - 1, mode)})"
  when 31 then "(?#{pick('i', 'm', '-i', 'a', 'u')})"
  when 32
    $groups > 0 && $names.empty? ? "(?(#{R.rand(1..$groups)})#{seq(depth - 1, mode)}|#{seq(depth - 1, mode)})" : lit
  else
    if mode == 'calls' then $groups += 1; "(#{lit}\\g<#{$groups}>?#{lit})"
    else lit
    end
  end
end

def seq(depth, mode) = Array.new(R.rand(1..4)) { atom(depth, mode) + (R.rand(3) == 0 ? quant : '') + (R.rand(25) == 0 ? quant : '') }.join
def alt(depth, mode) = Array.new(pick(1, 1, 1, 2, 3)) { R.rand(12) == 0 ? '' : seq(depth, mode) }.join('|')

SCRAPS = ['(', ')', '[', ']', '{', '}', '?', '*', '+', '|', '\\', '(?', '(?<', '(?<a>', '\\k<', '\\g<', '>', '{2,1}', '&&', '[:', ':]', '-',
          '\\p{', '\\x', '\\u', '\\u{', '\\c', '\\M-', '\\C-', '\\8', '\\0', '(?#', '#', ' ', '^', "\xff".b, "\xe3\x81".b, '\\400', '\\k<1>', '(?i', ':', ',', '1'].freeze

count.to_i.times do
  $groups = 0
  $names = []
  pat = if mode == 'broken' then Array.new(R.rand(1..7)) { (R.rand(3) == 0 ? seq(1, 'plain') : pick(*SCRAPS)).b }.join
        else alt(3, mode).b
        end
  extra = mode == 'plain' ? ["\n", ' ', 'aa', 'ab', 'bc'] : ["\n"]
  sub = Array.new(R.rand(0..10)) { pick(*LETTERS, *LETTERS, *extra) }.join.b
  sub << "\xff".b if mode == 'broken' && R.rand(20) == 0
  fl = [('i' if R.rand(mode == 'case' ? 1.2 : 5) < 1), ('m' if R.rand(6) == 0), ('x' if R.rand(10) == 0)].join
  hex = ->(s) { s.empty? ? '-' : s.unpack1('H*') }
  puts "#{hex[pat]} #{fl.empty? ? '-' : fl} #{hex[sub]}"
end
