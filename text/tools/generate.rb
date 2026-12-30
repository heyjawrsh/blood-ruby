# Prints probe input: edge values, values harvested from CRuby's own tests and specs, and seeded
# random values. Run it with CRuby 4.1.0.
#   ruby text/tools/generate.rb [--extra] SEED [OP...]
# RUBY_SOURCE names the CRuby source tree to harvest; by default .ref/ruby in this repository or in
# its main checkout.
require "prism"

EXTRA = ARGV.delete("--extra")
SEED = (ARGV.shift || "1").to_i
ONLY = ARGV.dup
R = Random.new(SEED)
Encoding.default_external = Encoding::UTF_8

root = File.expand_path("../..", __dir__)
common = File.expand_path(`git -C #{root} rev-parse --git-common-dir`.chomp, root)
SOURCE = [ENV["RUBY_SOURCE"], "#{root}/.ref/ruby", "#{File.dirname(common)}/.ref/ruby"].compact.find { File.directory?(_1) }
abort "no CRuby source tree found, set RUBY_SOURCE" unless SOURCE

# --- Harvest -------------------------------------------------------------------------------------
class Harvest < Prism::Visitor
  attr_reader :ints, :floats, :strings

  def initialize
    @ints, @floats, @strings = {}, {}, {}
  end

  def visit_integer_node(node)
    @ints[node.value] = true
    @ints[-node.value] = true
  end

  def visit_float_node(node)
    @floats[[node.value].pack("G")] = true
    @floats[[-node.value].pack("G")] = true
  end

  def visit_string_node(node) = (@strings[node.unescaped.b] = true)
  def visit_symbol_node(node) = (@strings[node.unescaped.b] = true)
end

FILES = Dir["#{SOURCE}/test/ruby/test_{integer,integer_comb,bignum,numeric,float,sprintf,sprintf_comb,string,symbol,m17n,m17n_comb,rational,rational2,complex,complex2,literal}.rb"] +
        Dir["#{SOURCE}/spec/ruby/core/{integer,float,string,kernel,symbol,rational,complex}/{,shared/,fixtures/}*.rb"]
harvest = Harvest.new
FILES.sort.each { |path| Prism.parse_file(path).value.accept(harvest) }
H_INTS = harvest.ints.keys.select { _1.bit_length < 5000 }.freeze
H_FLOATS = harvest.floats.keys.map { _1.unpack1("G") }.freeze
H_STRINGS = harvest.strings.keys.select { _1.bytesize <= 300 }.freeze

# --- Values --------------------------------------------------------------------------------------
E_INTS = [
  *-3..3, 7, 8, 9, 10, 16, 31, 32, 33, 35, 36, 37, 63, 64, 65, 99, 100, 101, 127, 128, 255, 256, 1000,
  *[15, 16, 24, 31, 32, 48, 52, 53, 54, 61, 62, 63, 64, 65, 66, 95, 96, 127, 128, 129, 191, 192, 255, 256, 512, 1022, 1023, 1024, 1025, 2000]
    .flat_map { |k| [2**k - 1, 2**k, 2**k + 1] },
  *[5, 9, 10, 15, 16, 17, 18, 19, 20, 22, 23, 30, 50, 100, 308, 309, 310].flat_map { |k| [10**k - 1, 10**k, 10**k + 1, 5 * 10**k, 5 * 10**k - 1, 15 * 10**k] },
  2**1024 - 2**970, 2**1024 - 2**970 - 1, 2**1024 - 2**971, 2**64 - 2**11, 3**200, 7**100
].flat_map { [_1, -_1] }.uniq.freeze

def float_bits(n) = [n].pack("Q>").unpack1("G")

E_FLOATS = [
  0.0, 1.0, 0.5, 1.5, 2.5, 3.5, 0.1, 0.2, 0.3, 0.7, 1.1, 2.675, 1.005, 0.49999999999999994, 0.5000000000000001,
  1e15, 1e16, 9.99e15, 999999999999999.9, 123456789012345.6, 9007199254740991.0, 9007199254740992.0, 9007199254740993.0, 1e17, 1e20, 1e21, 1e22, 1e23,
  1e-1, 1e-2, 1e-3, 1e-4, 1e-5, 0.0001, 0.00012345, 0.00009999, 1e-6, 1e-7, 1e100, 1e-100, 1e99, 1e-99, 1e308, 1e-308, 1e-307, 1e-320,
  Float::MAX, Float::MIN, Float::EPSILON, Float::DIG.to_f, Float::MAX.prev_float, Float::MIN.prev_float, Float::MIN.next_float,
  5e-324, 1e-323, 4611686018427387904.0, 9223372036854775807.0, 9223372036854774784.0, 18446744073709551616.0, 4611686018427387392.0,
  *(0..40).map { |k| 10.0**k }, *(1..40).map { |k| 10.0**-k }, *(-1074..1023).step(37).map { |k| Math.ldexp(1.0, k) },
  *(50..70).flat_map { |k| x = Math.ldexp(1.0, k); [x.prev_float, x, x.next_float] },
  *(0..30).map { |k| k + 0.5 }, Float::INFINITY, Math::PI, Math::E
].flat_map { [_1, -_1] }.push(Float::NAN, float_bits(0x7ff8000000000001), float_bits(0xfff8000000000000)).freeze

def rand_int
  case R.rand(10)
  when 0..2 then R.rand(-100..100)
  when 3 then R.rand(-(2**62)..2**62)
  when 4 then R.rand(-(2**64)..2**64)
  when 5 then (R.rand(2) * 2 - 1) * (2**R.rand(1..200) + R.rand(-2..2))
  when 6 then E_INTS.sample(random: R)
  when 7 then H_INTS.sample(random: R)
  else R.rand(-(2**(b = R.rand(1..700)))..2**b)
  end
end

def rand_float
  case R.rand(10)
  when 0..2 then x = R.bytes(8).unpack1("G")
  when 3 then R.rand * 10**R.rand(-5..18)
  when 4 then R.rand(-1000..1000) / 10.0**R.rand(0..4)
  when 5 then Math.ldexp(R.rand(2**53), R.rand(-1100..960))
  when 6 then E_FLOATS.sample(random: R)
  when 7 then H_FLOATS.sample(random: R)
  when 8 then R.rand(-10**6..10**6) + 0.5
  else R.rand(-10**R.rand(1..18)..10**18).to_f
  end
end

PIECES = ["a", "Z", "0", "9", "_", "é", "日本", "\u{1f600}", "\u0085", "\u200b", "\u00a0", "\u0378", "\ue000", "\u{10ffff}", "\ufeff", "\"", "\\", "#", "\#{", "\#$", "\#@",
          "\n", "\r", "\t", "\f", "\v", "\b", "\a", "\e", "\0", "\x01", "\x7f", " ", "$", "@", "{", "}", "?", "!", "=", "+", "-", "[]", "\xff", "\x80", "\xc3", "\xe3\x81",
          "\xf0\x9f\x98", "\xed\xa0\x80", "\xc0\x80", "\xf4\x90\x80\x80"].map(&:b).freeze

def rand_string
  case R.rand(4)
  when 0 then R.bytes(R.rand(0..8))
  when 1 then H_STRINGS.sample(random: R)
  when 2 then Array.new(R.rand(1..4)) { [R.rand(16) == 0 ? R.rand(0x10000..0x10ffff) : (c = R.rand(0x3100)) ].pack("U").b }.join
  else Array.new(R.rand(0..6)) { PIECES.sample(random: R) }.join
  end
end

SYMBOLS = (%w[a A é É foo foo? foo! foo= foo?= foo!= foo== FOO FOO= FOO? é? É= @a @@a @A @1 @@1 @ @@ @a= @a? @é $a $1 $10 $1a $01 $ $$ $-w $-é $-- $-ww $- $_ $a? $a= $é
              + - * / ** % ! != !~ !@ ~ ~@ +@ -@ == === =~ = => < <= << <=> > >= >> & | ^ [] []= [ ] [=] [][] ` nil true self class 1 1a a1 a-b a.b a,b _ _1 __ =a a=b] +
           ["", " ", "a ", " a", "a\0", "\0", "&&", "||", "..", "<<=", "<=>=", "a\n", "[]?", "[]==", "$-é1", "\u0085", "a\u0085", "\u200b", "\u00a0", "a\u00a0", "\u{10ffff}", "$\x7f", "a\x7f", "\u0301"] +
           (0x21..0x7e).flat_map { |c| [c.chr, "$#{c.chr}", "a#{c.chr}", "$-#{c.chr}", "@#{c.chr}", "#{c.chr}="] }).map(&:b).freeze

NUMBER_PIECES = ["0", "1", "7", "8", "9", "a", "f", "z", "Z", "_", "__", ".", "e", "E", "+", "-", " ", "\t", "\n", "\v", "\0", "0x", "0X", "0b", "0B", "0o", "0O", "0d", "0D", "x", "b", "o", "d", "p", "P",
                 "12", "123", "00", "000", "1234567890", "18446744073709551616", "9223372036854775807", "e10", "e-5", "e400", "e-400", "p3", "p-3", "0.5", ".5", "5.", "é", "\xff", "Infinity", "NaN", "nan", "inf"].map(&:b).freeze

NUMBERS = ["", "0", "-0", "+0", "1", "-1", "+1", "1_000", "1__000", "_1", "1_", "0_8", "08", "0b1", "0b", "0b2", "0x", "0xg", "0x_1", "0x1_", "0_x1", "0o17", "0o8", "017", "0d19", "0d", "+0x1f", "-0b101", "- 1", "+-1", "--1",
           " 12", "12 ", " 12 ", "\n12\n", "12\0", "\00012", "1 2", "12abc", "0 ", "0_", "00", "0_0", "0__0", "00_1", "0x0x1", "1e5", "1e", "1e+", "1e-", "1e5_0", "1_0e5", "1e_5", "1._5", "1_.5", "1.5_", "1.5_5", "1.5__5", "1.", "1.e5", ".5", "-.5", ".", "+.5", "0.", "0.5", "00.5", "1.5.5", "1..5", "1.5e3.5",
           "0x1.8", "0x1.8p1", "0x1p", "0x1p+", "0x1p-3", "0x.8", "0x.8p4", "0x1.", "0x1.p1", "0xA", "0xa.a", "0x1p99999", "0x1p-99999", "-0x1p3", "0x0p1", "0x00.1", "0x1_0", "0x1_0p1", "0x1p1_0", "0x123456789abcdef01234567", "0x1.0000000000000800000001", "0x1.00000000000008", "0x1.fffffffffffff8", "0x1p-1074", "0x1p-1075", "0x1.8p-1075", "0x0.0000000001p0",
           "1e308", "1e309", "-1e309", "1.7976931348623157e308", "1.7976931348623158e308", "1.7976931348623159e308", "4.9e-324", "2.4703282292062327e-324", "2.4703282292062328e-324", "2.5e-324", "1e-400", "0e999999999999", "1e99999999999999999999", "1e-99999999999999999999", "0.0000000000e400",
           "2.2250738585072011e-308", "2.2250738585072012e-308", "2.2250738585072014e-308", "9007199254740993", "9007199254740992.5", "9007199254740993.0000000000000000000000000000001", "0.1e1_0", "Infinity", "-Infinity", "NaN", "inf", "nan", "infinity",
           "1" * 70, "1" * 70 + ".5", "0." + "1" * 80, "0." + "0" * 80 + "1", "1." + "0" * 70 + "1", "1_" * 40 + "1", "1_" * 40 + "1.5", "0.1_" + "1_" * 60 + "1", "1" * 400, "0." + "0" * 400 + "1", "9" * 25, "z" * 30, "1" * 64, "1" * 65, "0" * 100 + "1", "0" * 100 + ".5", "0" * 400 + "1.5"].map(&:b).freeze

def rand_number
  case R.rand(6)
  when 0 then Array.new(R.rand(1..5)) { NUMBER_PIECES.sample(random: R) }.join.b
  when 1
    x = rand_float
    x.finite? ? [x.to_s, "%.17g" % x, "%.#{R.rand(0..30)}f" % x, "%.#{R.rand(0..40)}e" % x, "%a" % x].sample(random: R) : x.to_s
  when 2
    s = rand_int.to_s
    R.rand(3).times { s.insert(R.rand(0..s.size), "_") }
    s
  when 3 then "#{rand_int.abs}.#{R.rand(10**R.rand(1..30)).to_s.rjust(R.rand(1..30), "0")}#{"e#{R.rand(-330..310)}" if R.rand(2) == 0}"
  when 4 then R.rand(2) == 0 ? H_STRINGS.sample(random: R) : NUMBERS.sample(random: R)
  else # Halfway between two floats, and just off it.
    x = rand_float.abs
    next_up = x.next_float
    return "1" unless x.finite? && next_up.finite?
    middle = (x.to_r + next_up.to_r) / 2
    digits = middle.numerator * 10**1100 / middle.denominator + R.rand(-1..1)
    text = digits.to_s
    "#{text}e-1100"
  end.b
end

FORMATS = %w[%d %i %u %x %X %o %b %B %e %E %f %g %G %a %A %s %p %c %%].freeze
FLAGS = ["", " ", "#", "+", "-", "0", "+0", "-0", "0-", "# ", "#0", "+#", " 0", "+ ", " +", "-+", "#-", "#+0", "##", "00"].freeze
WIDTHS = ["", *(1..40).map(&:to_s)].freeze
PRECISIONS = ["", ".", *(0..40).map { ".#{_1}" }].freeze
BAD_FORMATS = ["%", "%%", "%5%", "%-%", "%z", "%y", "%5", "%.", "%.5", "%-", "% ", "%\n", "%\0", "%é", "%1$", "%1$d", "%2$d %1$d", "%1$d %d", "%d %1$d", "%0$d", "%1$1$d", "%3$d", "%*d", "%*1$d", "%1$*2$d", "%-*d", "%.*f", "%.*2$f", "%1$.*2$f", "%**d", "%5*d", "%*5d", "%5.5.5d", "%.5.5d", "%.5+d", "%5+d", "%5 d",
               "%<a>d", "%{a}", "%<a>", "%<a", "%{a", "%<a>{b}", "%{a}d", "%d%{a}", "%<a><b>d", "%{}", "%99999999999d", "%.99999999999d", "%99999999999$d", "%2147483648d", "%.2147483648f", "%ld", "%hd", "%c%c", "%5c", "%-5c", "%.3c", "%s", "%.0s", "%5.1s", "%-5.1s|", "%s%s%s%s", "a%sb%dc", "é%5sé", "日本%-6s|", "%5s", "%-8s|", "%08s", "%+s", "%#s", "%#p", "%.2p", "%010p"].map(&:b).freeze

def rand_format
  case R.rand(12)
  when 0 then BAD_FORMATS.sample(random: R)
  when 1 then H_STRINGS.select { _1.include?("%") }.sample(random: R)
  when 2 then Array.new(R.rand(1..5)) { ["%", "d", "f", "s", "x", "1$", "2$", "*", ".", "5", "0", "-", "+", " ", "#", "<a>", "{b}", "c", "é", "%%"].sample(random: R) }.join.b
  else
    f = FORMATS.sample(random: R)
    body = "%" + FLAGS.sample(random: R) + (R.rand(3) == 0 ? "" : WIDTHS.sample(random: R)) + (R.rand(2) == 0 ? "" : PRECISIONS.sample(random: R)) + f[1]
    R.rand(8) == 0 ? body + "|" + FORMATS.sample(random: R) : body
  end.b
end

# Exactly halfway between two subnormal floats, and just off it.
SUBNORMAL_TIES = [0, 1, 2, 3, 5, 15, *[20, 21, 22, 23, 31, 32, 33, 40, 51, 52].flat_map { [2**_1 - 1, 2**_1 + 1, 2**_1 - 3] }, *Array.new(200) { R.rand(2**R.rand(1..52)) }]
  .flat_map { |m| n = (2 * m + 1) * 5**1075; ["#{n}e-1075", "#{n * 10 + 1}e-1076", "#{n * 10 - 1}e-1076"] }.map(&:b).freeze

def bits(x) = [x].pack("G").unpack1("H*")
def hex(s) = s.empty? ? "-" : s.unpack1("H*")

def small_int = [R.rand(-20..20), R.rand(-300..300), rand_int].sample(random: R)

def rand_argument
  case R.rand(12)
  when 0..4 then "i:#{small_int}"
  when 5..8 then "f:#{bits(rand_float)}"
  when 9 then "s:#{hex(rand_number)}"
  when 10 then "s:#{hex(rand_string)}"
  else "n"
  end
end

# An argument that suits the conversion, most of the time.
def argument_for(format)
  case format[-1]
  when "d", "i", "u", "x", "X", "o", "b", "B" then R.rand(8) == 0 ? rand_argument : "i:#{small_int}"
  when "e", "E", "f", "g", "G", "a", "A" then R.rand(8) == 0 ? rand_argument : "f:#{bits(rand_float)}"
  when "s", "p" then R.rand(3) == 0 ? rand_argument : "s:#{hex(rand_string)}"
  when "c" then R.rand(3) == 0 ? rand_argument : "i:#{R.rand(3) == 0 ? R.rand(0x110010) : R.rand(256)}"
  else rand_argument
  end
end

# Prints a format case unless a width or precision would make gigabytes of output on both sides.
def format_case(op, head, format, args)
  huge = ->(n) { n.abs.between?(200_000, 2**31) }
  return if format.scan(/\d+/n).any? { huge[_1.to_i] }
  return if format.include?("*") && args.any? { |a| a.start_with?("i:") ? huge[a[2..].to_i] : a.start_with?("f:") && (x = [a[2..]].pack("H*").unpack1("G")).finite? && huge[x.to_i] }
  puts [op, *head, hex(format), *args].join(" ")
end

# --- Operations ----------------------------------------------------------------------------------
INT_OPS = %w[+ - * / % ** & | ^ << >> <=> == divmod fdiv gcd lcm remainder pow].freeze

# Whether both sides can answer in reasonable time and memory: CRuby has no limit below 2**34 bits.
def feasible?(op, a, b)
  case op
  when "**", "pow" then a.abs < 2 || (size = a.bit_length * b.abs) < 2**16 || size > 2**36
  when "<<", ">>"
    count = op == "<<" ? b : -b
    a == 0 || count < 2**14 || count > 2**62
  else true
  end
end

GENERATORS = {}
def op(name, &block) = (GENERATORS[name] = block)

op("ftos") do
  (E_FLOATS + H_FLOATS).each { puts "ftos #{bits(_1)}" }
  60_000.times { puts "ftos #{R.bytes(8).unpack1("H*")}" }
  40_000.times { puts "ftos #{bits(rand_float)}" }
end
op("itos") do
  E_INTS.each { |n| [*2..36].each { |r| puts "itos #{n} #{r}" } }
  H_INTS.each { |n| puts "itos #{n} 10", "itos #{n} #{R.rand(2..36)}" }
  [-2**70, -2**31 - 1, -2**31, -1, 0, 1, 37, 2**31 - 1, 2**31, 2**70].each { |r| [0, 5, 2**70].each { |n| puts "itos #{n} #{r}" } }
  10_000.times { puts "itos #{rand_int} #{R.rand(2..36)}" }
  10.times { puts "itos #{R.rand(2**20_000)} #{R.rand(2..36)}" }
end
%w[sinspect sdump].each do |name|
  op(name) do
    %w[utf8 ascii binary].each do |e|
      (0..255).each { |b| puts "#{name} #{e} #{hex([b].pack("C"))}", "#{name} #{e} #{hex([b, 0x23, b, 0x24].pack("C*"))}" }
      H_STRINGS.each { puts "#{name} #{e} #{hex(_1)}" }
      8_000.times { puts "#{name} #{e} #{hex(rand_string)}" }
    end
    (0x80..0x3ffff).step(name == "sinspect" ? 7 : 61) { |c| puts "#{name} utf8 #{hex([c].pack("U").b)}" unless (0xd800..0xdfff).cover?(c) }
  end
end
op("syminspect") do
  (SYMBOLS + H_STRINGS + NUMBERS).each { puts "syminspect #{hex(_1)}" }
  SYMBOLS.sample(150, random: R).product(SYMBOLS.sample(60, random: R)) { |a, b| puts "syminspect #{hex(a + b)}" }
  10_000.times { puts "syminspect #{hex(rand_string)}" }
  (0x80..0x3000).step(3) { |c| puts "syminspect #{hex([c].pack("U").b)}" }
end
op("stoi") do
  NUMBERS.each { |s| [0, *2..36].each { |r| puts "stoi #{hex(s)} #{r}" } }
  H_STRINGS.each { |s| [0, 2, 8, 10, 16, 36, R.rand(3..35)].each { |r| puts "stoi #{hex(s)} #{r}" } }
  [-2**70, -2**31, -37, -36, -10, -2, -1, 1, 37, 2**31, 2**70].each { |r| ["", "12", "0x1f", "zz"].each { |s| puts "stoi #{hex(s)} #{r}" } }
  30_000.times { puts "stoi #{hex(rand_number)} #{[0, 2, 3, 7, 8, 10, 10, 16, 36].sample(random: R)}" }
end
op("kint") do
  (1..90).each { |n| ["", "0x", "0b", "0o", "0"].each { |p| d = Array.new(n) { R.rand(2) }.join; puts "kint #{hex("#{p}#{d}")}", "kint #{hex("-#{p}#{d.tr("01", "71")}")}", "kint #{hex(" #{p}#{d}_1 ")}" } }
  (NUMBERS + H_STRINGS).each { puts "kint #{hex(_1)}" }
  30_000.times { puts "kint #{hex(rand_number)}" }
end
op("kintb") do
  NUMBERS.each { |s| [*-36..0, *2..36].each { |r| puts "kintb #{hex(s)} #{r}" } }
  H_STRINGS.sample(400, random: R).each { |s| [0, 2, 8, 10, 16, 36, -2, -8, -10, -16, -1].each { |r| puts "kintb #{hex(s)} #{r}" } }
  [-2**70, -2**31, -37, -36, 1, 37, 2**31, 2**70].each { |r| ["", "12", "0x1f", "zz"].each { |s| puts "kintb #{hex(s)} #{r}" } }
  20_000.times { puts "kintb #{hex(rand_number)} #{[*-36..36].sample(random: R)}" }
end
%w[stof kfloat].each do |name|
  op(name) do
    (NUMBERS + H_STRINGS + SUBNORMAL_TIES).each { puts "#{name} #{hex(_1)}" }
    # Every length around the limits on digits, decimal and hex, with and without an underscore.
    (1..90).each do |n|
      d = Array.new(n) { R.rand(10) }.join
      x = Array.new(n) { "0123456789abcdefABCDEF"[R.rand(22)] }.join
      [d, "0.#{d}", "1.#{d}", "#{d}.#{d}", "0.000#{d}", "#{d}.5", "#{d}e5", "#{d}e-#{n + 300}", "0x#{x}", "0x.#{x}", "0x1.#{x}", "0x#{x}.#{x}", "0x1.#{x}p-1060", "0x#{x}p#{R.rand(-1100..1000)}"].each do |t|
        cut = R.rand(t.index(/\d[\da-fA-F]*\z/) || 0...t.size) + 1
        [t, "-#{t}", "#{t} ", "#{t}_1", t.dup.insert(cut, "_"), "#{t}z"].each { puts "#{name} #{hex(_1.b)}" }
      end
    end
    60_000.times { puts "#{name} #{hex(rand_number)}" }
  end
end
op("iop") do
  small = E_INTS.select { _1.bit_length < 140 }
  INT_OPS.each do |name|
    emit = ->(a, b) { puts "iop #{name} #{a} #{b}" if feasible?(name, a, b) }
    small.sample(110, random: R).product(small.sample(110, random: R)) { |a, b| emit[a, b] }
    [0, 1, -1, 2, -2, 2**62, 2**63 - 1, 2**63, -2**62, -2**63, -2**63 - 1, 2**64].repeated_permutation(2) { |a, b| emit[a, b] }
    3_000.times { emit[H_INTS.sample(random: R), H_INTS.sample(random: R)] }
    6_000.times { emit[rand_int, R.rand(3) == 0 ? R.rand(-70..70) : rand_int] }
    if %w[** pow << >>].include?(name)
      3_000.times { emit[rand_int, R.rand(-130..130)] }
      [0, 1, -1, 2, -2, 3, -3, 5, -5, 7, 10, -10, 2**62, -2**62, 2**63 - 1, -2**63, 2**64, -2**64 - 1].each { |a| (-135..135).each { |b| emit[a, b] } }
      E_INTS.each { |a| [0, 1, 2, 3, 61, 62, 63, 64, 65, 2**62 - 1, 2**62, 2**63, 2**65, 2**66 - 1, 2**66, 2**67, 2**130].each { |b| emit[a, b]; emit[a, -b] } }
    end
  end
end
op("iun") do
  %w[-@ ~ abs bit_length bit_count to_f].each do |name|
    (E_INTS + H_INTS).each { puts "iun #{name} #{_1}" }
    5_000.times { puts "iun #{name} #{rand_int}" }
  end
  20_000.times { # Around the halfway points of to_f.
    m, k = R.rand(2**52...2**53), R.rand(1..980)
    puts "iun to_f #{(((2 * m + 1) << k) >> 1) + R.rand(-1..1)}"
  }
end
op("isqrt") do
  (E_INTS + H_INTS).each { puts "isqrt #{_1}" }
  5_000.times { n = rand_int.abs; puts "isqrt #{n}", "isqrt #{n * n}", "isqrt #{n * n - 1}", "isqrt #{n * n + 2 * n}" }
end
op("iround") do
  names = %w[round floor ceil truncate] + (EXTRA ? %w[round:even round:down] : [])
  names.each do |name|
    E_INTS.each { |n| [*-30..2, 20, -40, -310].each { |d| puts "iround #{name} #{n} #{d}" } }
    [-2**70, -2**31 - 1, 2**31 - 1, 2**31, 2**70].each { |d| [0, 5, -5, 2**70].each { |n| puts "iround #{name} #{n} #{d}" } }
    H_INTS.each { |n| puts "iround #{name} #{n} #{R.rand(-25..2)}" }
    5_000.times { n = rand_int; puts "iround #{name} #{n} #{-R.rand(0..n.abs.to_s.size + 2)}" }
    3_000.times { k = R.rand(1..30); puts "iround #{name} #{(R.rand(-10**R.rand(1..25)..10**20) * 10 + 5) * 10**(k - 1) + R.rand(-1..1)} #{-k}" }
  end
end
op("ipowmod") do
  edges = [0, 1, -1, 2, -2, 3, 7, 10, 2**31, 2**32 - 1, 2**62, 2**63 - 1, -2**63, 2**64, 2**70 + 1, -2**70]
  edges.repeated_permutation(3) { |a, b, m| puts "ipowmod #{a} #{b} #{m}" }
  10_000.times { puts "ipowmod #{rand_int} #{R.rand(4) == 0 ? rand_int : R.rand(0..500)} #{rand_int}" }
end
op("icmpf") do
  E_FLOATS.each { |x| ([0, 1, -1, 2**62, 2**63, 2**70, -2**63] + (x.finite? ? [x.to_i - 1, x.to_i, x.to_i + 1] : [2**1024, -2**1100])).each { |n| puts "icmpf #{n} #{bits(x)}" } }
  15_000.times { puts "icmpf #{rand_int} #{bits(rand_float)}" }
  15_000.times { x = rand_float; puts "icmpf #{x.finite? ? x.to_i + R.rand(-1..1) : 5} #{bits(x)}", "icmpf #{n = rand_int} #{bits(n.to_f)}" }
end
op("fun") do
  %w[to_i floor ceil round truncate].each do |name|
    (E_FLOATS + H_FLOATS).each { puts "fun #{name} #{bits(_1)}" }
    12_000.times { puts "fun #{name} #{bits(rand_float)}" }
  end
end
op("fop") do
  %w[divmod % **].each do |name|
    some = E_FLOATS.sample(110, random: R) + [0.0, -0.0, Float::INFINITY, -Float::INFINITY, Float::NAN, 1.0, -1.0, 2.0, 0.5, -0.5, -2.5]
    some.product(some) { |a, b| puts "fop #{name} #{bits(a)} #{bits(b)}" }
    15_000.times { puts "fop #{name} #{bits(rand_float)} #{bits(rand_float)}" }
    10_000.times { puts "fop #{name} #{bits(R.rand(-1000..1000) / 10.0)} #{bits(R.rand(-100..100) / 10.0)}" }
    10_000.times { puts "fop #{name} #{bits(R.rand * 100)} #{bits(R.rand * 20 - 10)}" }
  end
end
CASE_METHODS = %w[upcase downcase capitalize swapcase].freeze
CASE_OPTIONS = (["-"] + (names = %w[ascii turkic lithuanian fold]) + names.product(names).map { _1.join(",") } + %w[turkic,lithuanian,ascii fold,fold,fold]).freeze
LETTERS = (0x41..0x1ffff).reject { (0xd800..0xdfff).cover?(_1) }.select { |c| c < 0x250 || (s = [c].pack("U")).swapcase != s }.freeze
ENCODINGS = %w[utf8 ascii binary].freeze

# Text in a mix of scripts, sometimes broken.
def rand_text
  text = case R.rand(6)
  when 0 then rand_string
  when 1 then Array.new(R.rand(1..12)) { R.rand(0x20..0x7e) }.pack("C*")
  else Array.new(R.rand(1..8)) { [R.rand(4) == 0 ? R.rand(0x20..0x7e) : LETTERS.sample(random: R)].pack("U").b }.join
  end
  text = text.dup.tap { _1.insert(R.rand(0.._1.bytesize), ["\xff", "\x80", "\xc3", "\xe1\xbc"].sample(random: R).b) } if R.rand(8) == 0
  text.b
end

op("scase") do
  CASE_METHODS.each do |m|
    CASE_OPTIONS.each { |o| ENCODINGS.each { |e| ["", "iI", "a\xff", "\xffA", "ßﬁǆΐİı", "ΑΣ ΣΑΣ", "hELLO wORLD"].each { |t| puts "scase #{m} #{e} #{o} #{hex(t.b)}" } } }
    H_STRINGS.each { puts "scase #{m} utf8 - #{hex(_1)}" }
    8_000.times { puts "scase #{m} #{ENCODINGS.sample(random: R)} #{CASE_OPTIONS.first(5).sample(random: R)} #{hex(rand_text)}" }
  end
end
%w[scasecmp scasecmpq].each do |name|
  op(name) do
    emit = ->(a, b) { ENCODINGS.each { |x| ENCODINGS.each { |y| puts "#{name} #{x} #{hex(a)} #{y} #{hex(b)}" } } }
    ["", "a", "A", "[", "`", "é".b, "É".b, "ß".b, "ss", "SS", "\xff".b, "ﬁ".b, "FI", "K".b, "k", "İ".b, "aé".b, "AÉ".b, "ab", "aéb".b].repeated_permutation(2) { |a, b| emit[a, b] }
    (0..255).each { |a| (0..255).each { |b| puts "#{name} binary #{hex([a].pack("C"))} binary #{hex([b].pack("C"))}" } }
    12_000.times do
      a = rand_text
      u = a.dup.force_encoding("UTF-8")
      b = u.valid_encoding? ? u.public_send(CASE_METHODS.sample(random: R)).b : a.dup
      b = b.byteslice(0, R.rand(0..b.bytesize)) + rand_text if R.rand(3) == 0
      puts "#{name} #{x = ENCODINGS.sample(random: R)} #{hex(a)} #{R.rand(3) == 0 ? ENCODINGS.sample(random: R) : x} #{hex(b)}"
    end
  end
end
SUCC_PIECES = ["a", "z", "Z", "A", "y", "0", "9", "8", "-", ".", " ", "<", ">", "é", "ÿ", "Ω", "ω", "я", "Я", "あ", "ん", "ヶ", "龥", "\u{9ffc}", "٩", "९", "０", "９", "ａ", "ｚ", "\u{1d7ff}", "\u{10ffff}", "\u{ffff}", "\u07ff", "\u007f", "\u{d7ff}", "\xff", "\x80", "\xc3", "\0", "\x7f", "ß", "ª", "ƻ", "ǆ"].map(&:b).freeze
op("ssucc") do
  words = %w[a z zz az Zz zZ a9 z9 Az zZ9 1.9.9 <<koala>> 1999zzz ZZZ9999 *** a-9 9-a a-z 1.9 -9 9 99 a!9 Z-9 9-Z 1-z -z- .z9. a.9.z] + ["", "-", "***", "\xff", "\xff\xff", "a\xff", "z\xff", "\0", "\x7f", "é", "zé", "あん", "日本"]
  ENCODINGS.each do |e|
    (words.map(&:b) + H_STRINGS).each { puts "ssucc #{e} #{hex(_1)}" }
    SUCC_PIECES.repeated_permutation(2) { |a, b| puts "ssucc #{e} #{hex(a + b)}" }
    15_000.times { puts "ssucc #{e} #{hex(R.rand(3) == 0 ? rand_text : Array.new(R.rand(1..6)) { SUCC_PIECES.sample(random: R) }.join)}" }
  end
end
# Characters that matter to normalization, by what they do.
"".unicode_normalize # Loads the tables.
NORMAL_POOLS = [
  UnicodeNormalize::DECOMPOSITION_TABLE.keys, UnicodeNormalize::KOMPATIBLE_TABLE.keys, UnicodeNormalize::CLASS_TABLE.keys, UnicodeNormalize::CLASS_TABLE.keys,
  UnicodeNormalize::COMPOSITION_TABLE.keys.map { _1[0] }.uniq, UnicodeNormalize::COMPOSITION_TABLE.keys.map { _1[1] }.uniq, UnicodeNormalize::COMPOSITION_TABLE.keys,
  [*"\u1100".."\u1113"], [*"\u1161".."\u1176"], [*"\u11a7".."\u11c3"], [0xac00, 0xac01, 0xac1c, 0xd788, 0xd7a3, 0xd7a4].pack("U*").chars, ["a", "e", "o", " ", "x", "日"]
].freeze
FORMS = %w[nfc nfd nfkc nfkd].freeze

def rand_normal
  pools = NORMAL_POOLS.sample(R.rand(1..4), random: R)
  text = Array.new(R.rand(1..(R.rand(3) == 0 ? 40 : 7))) { R.rand(12) == 0 ? [R.rand(0xac00..0xd7a3)].pack("U") : pools.sample(random: R).sample(random: R) }.join
  text = text.unicode_normalize(FORMS.sample(random: R).to_sym) if R.rand(3) == 0
  text = text.b
  text.insert(R.rand(0..text.bytesize), ["\xff", "\x80", "\xcc", "\xe1\xbc"].sample(random: R).b) if R.rand(40) == 0
  text
end

%w[snorm snormq].each do |name|
  op(name) do
    (FORMS + (EXTRA ? ["NFC", "foo", "é", ""] : [])).each do |f|
      ENCODINGS.each { |e| ["", "a", "é", "\xff", "a\u0301", "\u0344\xff"].each { |t| puts "#{name} #{f} #{e} #{hex(t.b)}" } }
    end
    FORMS.each do |f|
      H_STRINGS.each { puts "#{name} #{f} utf8 #{hex(_1)}" }
      40_000.times { puts "#{name} #{f} utf8 #{hex(R.rand(10) == 0 ? rand_text : rand_normal)}" }
      a = UnicodeNormalize::CLASS_TABLE.keys # Long runs to put in order.
      10.times { puts "#{name} #{f} utf8 #{hex("e#{Array.new(R.rand(30..400)) { a.sample(random: R) }.join}b".b)}" }
    end
  end
end

# `regex/tools/graphemes.rb` sweeps the rules; this checks the way through here.
GRAPHEME_PIECES = ["a", "\r", "\n", "\r\n", "\u0301", "\u200d", "\ufe0f", "\u{1f468}", "\u{1f469}", "\u{1f3fd}", "\u2764", "\u{1f1ef}", "\u{1f1f5}", "\u0915", "\u094d", "\u0937", "\u0903", "\u0600", "\u1100", "\u1161", "\u11a8", "\uac00", "\uac01", "\u200b", "é", "日", "\xff", "\xe3\x81"].map(&:b).freeze
op("sgraph") do
  ENCODINGS.each do |e|
    (["".b] + H_STRINGS).each { puts "sgraph #{e} #{hex(_1)}" }
    GRAPHEME_PIECES.repeated_permutation(2) { puts "sgraph #{e} #{hex(_1.join)}" }
    20_000.times { puts "sgraph #{e} #{hex(R.rand(4) == 0 ? rand_text : Array.new(R.rand(1..8)) { GRAPHEME_PIECES.sample(random: R) }.join)}" }
  end
end

RATIO_PIECES = (%w[0 1 2 7 10 12 0.5 .5 1. 00 / / / . _ __ e E e2 e-3 e+1 r R + - i j I J @ @ x 1/2 3/4 1.5 e400 e-400 0/5 1/0 3.141592653589793 1.5707963267948966 4.71238898038469] + [" ", "\n", "\0", "é", "\xff"]).map(&:b).freeze
RATIOS = %w[1/0 0/0 1/0.0 0/3 -0/3 1e400 1e-400 -1e-400 1e99999999999 0e99999999999 -1e-99999999999 1/3e99999999999 1e99999999999999999999999 -1e-99999999999999999999999 0e999999999999999999999999 1e4611686018427387903 1e4611686018427387904
            1e4611686018427387905 1e-4611686018427387903 1e-4611686018427387904 1e-4611686018427387905 0_.5 0_/2 1.0_e5 1.5_e5 0__1 1.0__5 0_ 0_x 1.00 1.0_0e2 .0_e1 00.50_ 1/2e 1r/2 1/2r 1.5/2.5 1/-2 1/+2 1.0e-2/3e-1 1e_1 1.r 1.e5 1/x 1/0x 1.0r5
            1@2 1@0 0@1 1/2@3 1@1/2 1.0@2 2@3.141592653589793 1/3@3.141592653589793 2@1.5707963267948966 1.5@4.71238898038469 1@-3.141592653589793 1@ 1@x 1@1x 1@1/ 1@1e 1/0i 1+1/0i 1@1/0 1_0+2_0i 1_i 1.i 1ei 1e+ 1e+i 1+ 1+-i 1+2jj i1 ii -i +J
            1/2/3 1e2/3 1/3e2 1e400i -0.0 -0i -0.0i 1e999999999999999999999999/2 1e-99999999999999999999999999/2 1e400@1 1@1e400 -0.0@1 0.0@1 0/5@1 1/3@0 1_@2 1@2_ 1@2__3 1/2_ 1/_2 1/0__1 1/05__ 1/1__+i 1._5+i].map(&:b).freeze

def rand_ratio(complex)
  case R.rand(complex ? 6 : 5)
  when 0 then rand_number
  when 1 then RATIOS.sample(random: R)
  when 2 then Array.new(R.rand(1..6)) { RATIO_PIECES.sample(random: R) }.join
  when 3 # A run of characters that are nearly always wrong somewhere.
    Array.new(R.rand(1..9)) { "0011259__../eE+-rij@ "[R.rand(21)] }.join
  when 4
    "#{["", "-", "+", " "].sample(random: R)}#{rand_part}#{"/#{rand_part}" if R.rand(2) == 0}#{["", " ", "x", "_"].sample(random: R) if R.rand(4) == 0}"
  else
    sign = -> { ["", "-", "+"].sample(random: R) }
    a, b = rand_part, rand_part
    ["#{sign[]}#{a}+#{b}i", "#{sign[]}#{a}-#{b}i", "#{sign[]}#{a}i", "#{sign[]}#{a}@#{sign[]}#{b}", "#{sign[]}#{a}/#{R.rand(1..99)}-#{b}/#{R.rand(1..99)}j"].sample(random: R)
  end.b
end

# A number without a sign, whose exponent stays small enough to compute with.
def rand_part
  s = R.rand(3) == 0 ? rand_int.abs.to_s : R.rand(1000).to_s
  s += ".#{R.rand(10**R.rand(1..20)).to_s.rjust(R.rand(1..20), "0")}" if R.rand(3) == 0
  s = s.dup.insert(R.rand(1..s.size), "_") if R.rand(6) == 0
  s += "e#{R.rand(-40..40)}" if R.rand(4) == 0
  s
end

{ "stor" => false, "krat" => false, "stoc" => true, "kcomp" => true, "kratf" => false, "kcompf" => true }.each do |name, complex|
  next if name.end_with?("f") && !EXTRA
  op(name) do
    # An exponent in the millions takes CRuby minutes.
    emit = ->(s) { puts "#{name} #{hex(s)}" unless s.delete("_").scan(/[eE][-+]?(\d+)/n).any? { |d,| d.to_i.between?(20_000, 2**35) } }
    (NUMBERS + H_STRINGS + RATIOS).each(&emit)
    RATIO_PIECES.repeated_permutation(3) { emit[_1.join] }
    60_000.times { emit[rand_ratio(complex)] }
  end
end

UNDUMP_PIECES = (%w[a \\n \\r \\t \\f \\v \\b \\a \\e \\\\ \\" \\# # \\q \\0 \\x41 \\xff \\xFF \\x4 \\xg \\u3042 \\u00e9 \\u12 \\ud800 \\udfff \\ue000 \\u{41} \\u{1F600} \\u{} \\u{110000} \\u{10ffff} \\u{d800} \\u{0000041} \\u{41 \\u \\x \\ " u { } 0] + [" ", "\n", "\\u{41 42}", "\\u{ 41  }", "\\u{41\t42", "\0", "é", "\xff"]).map(&:b).freeze
UNDUMP_ENDS = ['"', '"', '"', '"', "", '".dup', '".dup.force_encoding("UTF-8")', '".force_encoding("ASCII-8BIT")', '".force_encoding("us-ascii")', '".force_encoding("nope")', '".force_encoding("")', '".force_encoding("UTF-8"', '".force_encoding("UTF-8")x', '".force_encoding(")', '".force_encoding("', '".force_encoding("UTF-8"x)', '".dup.dup.force_encoding("UTF-8")', '"x'].map(&:b).freeze
op("sundump") do
  ENCODINGS.each do |e|
    H_STRINGS.each { |s| puts "sundump #{e} #{hex(s)}", "sundump #{e} #{hex("\"#{s}\"".b)}", "sundump #{e} #{hex(s.dup.force_encoding("UTF-8").dump.b)}" }
    UNDUMP_ENDS.each { |t| ["", "a", "\\u0041", "\\xff"].each { |s| puts "sundump #{e} #{hex("\"#{s}#{t}".b)}" } }
    UNDUMP_PIECES.repeated_permutation(2) { |pair| puts "sundump #{e} #{hex("\"#{pair.join}\"".b)}" }
    (0..255).each { |b| puts "sundump #{e} #{hex("\"\\".b + b.chr.b + "41\"")}", "sundump #{e} #{hex([b].pack("C"))}", "sundump #{e} #{hex([b, 34].pack("C*"))}" }
    [Encoding::UTF_8, Encoding::US_ASCII, Encoding::BINARY].each { |from| 5_000.times { puts "sundump #{e} #{hex(rand_string.dup.force_encoding(from).dump.b)}" } }
    20_000.times { puts "sundump #{e} #{hex((R.rand(20) == 0 ? "" : '"').b + Array.new(R.rand(0..5)) { UNDUMP_PIECES.sample(random: R) }.join + UNDUMP_ENDS.sample(random: R))}" }
  end
end
op("fmt") do
  FORMATS.each do |f|
    FLAGS.product(WIDTHS.sample(4, random: R), PRECISIONS.sample(5, random: R)) do |flag, width, precision|
      2.times { puts "fmt #{hex("%#{flag}#{width}#{precision}#{f[1]}")} #{argument_for(f)}" }
    end
  end
  small = [0, 1, -1, 5, 7, 8, -8, 15, 16, -16, 255, -255, -256, 2**63, -2**63, 2**64, -2**64, 2**70, -2**70, -(2**64) - 1, -5 * 8**30]
  %w[d x X o b B].each { |c| FLAGS.product(["", "12", "90"], ["", ".0", ".1", ".5", ".30"], small) { |g, w, p, n| puts "fmt #{hex("%#{g}#{w}#{p}#{c}")} i:#{n}" if R.rand(3) == 0 } }
  %w[e f g a].each { |c| FLAGS.product(["", "12", "30"], ["", ".0", ".1", ".5", ".20"], [0.0, -0.0, 1.0, -1.5, 0.5, 2.5, 1e10, 1e-5, 1e100, 123456.0, 999999.5, Float::NAN, -Float::INFINITY, Float::MAX, 5e-324]) { |g, w, p, x| puts "fmt #{hex("%#{g}#{w}#{p}#{c}")} f:#{bits(x)}" if R.rand(3) == 0 } }
  (BAD_FORMATS + H_STRINGS.select { _1.include?("%") }).each { |f| ["", "i:5", "i:5 i:6", "i:5 i:-6 i:7", "s:c3a9", "f:3ff8000000000000 i:3", "n"].each { |a| format_case("fmt", [], f, a.split) } }
  [0, 1, 5, 100, 400, 1026, 1027, 1100].each { |p| [0.1, 1e300, 5e-324, 123.456, Float::MAX].each { |x| %w[f e g a].each { |c| puts "fmt #{hex("%.#{p}#{c}")} f:#{bits(x)}", "fmt #{hex("%#.#{p}#{c}")} f:#{bits(x)}" } } }
  # Every small precision and width, for every conversion.
  mantissas = [0, 1, 2, 3, 2**51, 2**51 + 1, 2**52 - 1, 2**52 - 2, 0xaf0cf34230dd9, *Array.new(5) { R.rand(2**52) }, *Array.new(3) { R.rand(2**26) << 26 }]
  shapes = [0, 1, 2, 1000, 1022, 1023, 1024, 1026, 1050, 1075, 2045, 2046].flat_map { |e| mantissas.map { |m| float_bits((R.rand(2) << 63) | (e << 52) | m) } }
  plain = [1.0, 0.5, 9.5, 99.95, 999999.5, 0.1, 1e22, 1e23, 123456789.0, 0.00012345, Float::INFINITY, Float::NAN]
  %w[a A e E f g G].each do |c|
    ["", *(0..20).map { ".#{_1}" }].each do |p|
      (shapes + plain).each { |x| puts "fmt #{hex("%#{p}#{c}")} f:#{bits(x)}", "fmt #{hex("%#{FLAGS.sample(random: R)}#{WIDTHS.sample(random: R)}#{p}#{c}")} f:#{bits(x)}" }
      FLAGS.each { |g| x = shapes.sample(random: R); puts "fmt #{hex("%#{g}#{p}#{c}")} f:#{bits(x)}", "fmt #{hex("%#{g}#{R.rand(1..40)}#{p}#{c}")} f:#{bits(-x)}" }
      n = p.delete(".")
      puts "fmt #{hex("%.*#{c}")} i:#{n} f:#{bits(shapes.sample(random: R))}" unless n.empty?
    end
  end
  %w[d i u x X o b B].each do |c|
    ["", *(1..24)].product(["", *(0..24).map { ".#{_1}" }]) { |w, p| 3.times { puts "fmt #{hex("%#{FLAGS.sample(random: R)}#{w}#{p}#{c}")} i:#{small.sample(random: R)}" } }
  end
  %w[s p c].each do |c|
    ["", *(1..12)].product(["", *(0..12).map { ".#{_1}" }]) { |w, p| 4.times { puts "fmt #{hex("%#{["", "-", "0", "+"].sample(random: R)}#{w}#{p}#{c}")} #{argument_for("%#{c}")}" } }
  end
  40_000.times do # Values that read as halfway cases in decimal.
    digits = R.rand(1..14)
    x = "#{R.rand(10**(digits - 1)...10**digits)}5e#{e = R.rand(2) == 0 ? -R.rand(0..digits + 2) : R.rand(-320..290)}".to_f
    x = [x, x.next_float, x.prev_float].sample(random: R) if R.rand(3) == 0
    c = R.rand(2) == 0 && e.between?(-17, 0) ? "f" : "egEG"[R.rand(4)]
    puts "fmt #{hex("%#{"#" if R.rand(6) == 0}.#{c == "f" ? [-e - 1, 0].max : c.downcase == "e" ? digits - 1 : digits}#{c}")} f:#{bits(x)}"
  end
  60_000.times do
    f = rand_format
    count = R.rand(20) == 0 ? R.rand(0..3) : [f.count("%*"), 1].max
    format_case("fmt", [], f, Array.new(count) { |i| i == 0 ? argument_for(f) : rand_argument })
  end
end

if EXTRA
  op("scaseb") do
    options = CASE_OPTIONS + %w[x ascii,x turkic,x x,ascii fold,ascii Ascii]
    CASE_METHODS.each do |m|
      options.each { |o| ENCODINGS.each { |e| ["", "a", "A", "1", "É", "é", "\xff", "ǅ"].each { |t| puts "scaseb #{m} #{e} #{o} #{hex(t.b)}" } } }
      5_000.times { puts "scaseb #{m} #{ENCODINGS.sample(random: R)} #{CASE_OPTIONS.first(5).sample(random: R)} #{hex(rand_text)}" }
    end
  end
  op("cclass") do
    (0..0x10ffff).each { |c| puts "cclass utf8 #{hex([c].pack("U").b)}" unless (0xd800..0xdfff).cover?(c) }
    %w[ascii binary].each { |e| (0..255).each { |c| puts "cclass #{e} #{hex([c].pack("C"))}" } }
  end
  op("fround") do
    %w[round floor ceil truncate round:even round:down].each do |name|
      E_FLOATS.each { |x| [*-23..30, -400, 40, 330, 2**31].each { |d| puts "fround #{name} #{bits(x)} #{d}" } }
      30_000.times { puts "fround #{name} #{bits(rand_float)} #{R.rand(-5..25)}" }
      30_000.times { k = R.rand(0..6); puts "fround #{name} #{bits((R.rand(-10**7..10**7) * 10 + 5) / 10.0**(k + 1))} #{k}" }
      5_000.times { x = rand_float; puts "fround #{name} #{bits(x)} #{x.finite? && x != 0 ? 14 - Math.log10(x.abs).floor + R.rand(-3..3) : 3}" }
    end
  end
  op("digits") do
    [0, 1, 9, 10, 2**62, 2**64, 10**40, -1].each { |n| [0, 1, -1, 2, 10, 2**63 - 1, 2**64, -2**64].each { |b| puts "digits #{n} #{b}" } }
    2_000.times { puts "digits #{rand_int} #{[10, R.rand(2..1000), rand_int].sample(random: R)}" }
  end
  op("fdivf") { 20_000.times { puts "fdivf #{rand_int} #{bits(rand_float)}" }; 3_000.times { puts "fdivf #{R.rand(-2**1200..2**1200)} #{bits(rand_float)}" } }
  op("fdiv") { E_FLOATS.sample(60, random: R).then { |s| s.product(s) { |a, b| puts "fdiv #{bits(a)} #{bits(b)}" } } }
  %w[shex soct].each { |name| op(name) { (NUMBERS + H_STRINGS).each { puts "#{name} #{hex(_1)}" }; 10_000.times { puts "#{name} #{hex(rand_number)}" } } }
  op("ilit") do
    ["0", "00", "07", "0_7", "0o17", "0O17", "0d19", "0D19", "0b101", "0B1_0", "0xff", "0XFF", "1_000", "0x1_f"].each { puts "ilit #{hex(_1)}" }
    3_000.times { n = rand_int.abs; puts "ilit #{hex([n.to_s, "0x#{n.to_s(16)}", "0b#{n.to_s(2)}", "0#{n.to_s(8)}", "0o#{n.to_s(8)}", n.to_s.gsub(/(\d)(?=\d{3}$)/, "\\1_")].sample(random: R))}" }
  end
  op("flit") do
    NUMBERS.grep(/\A\d[\d_]*(\.[\d_]+)?([eE][-+]?[\d_]+)?\z/).grep(/[.eE]/).reject { _1.match?(/__|_\z|_[.eE]|[.eE]_|\A0\d|[-+]_/) }.each { puts "flit #{hex(_1)}" }
    20_000.times { s = rand_number; puts "flit #{hex(s)}" if s.match?(/\A(0|[1-9]\d*)(\.\d+)?([eE][-+]?\d+)?\z/) && s.match?(/[.eE]/) }
  end
  op("fmth") do
    names = %w[a b foo é].map(&:b)
    2_000.times { f = ["%<a>d", "%{a}", "%<b>5.2f|%{a}", "%-5<a>s|", "%<a>-5s|", "%{é}", "%5{a}", "%<missing>d", "%{missing}", "%{a}%%", "%<a>p", "%<a>*d", "%<a>1$d", "%<a>x%d", "%<a", "%<a><b>s", "%{a}{b}", "%.1{a}", "%<a>c"].sample(random: R).b
      puts "fmth #{%w[utf8 ascii binary].sample(random: R)} #{hex(f)}#{names.sample(R.rand(1..4), random: R).map { " #{hex(_1)} #{rand_argument}" }.join}" }
  end
  op("fmta") do
    pieces = ["", "a", "é".b, "\xff".b, "日本".b]
    20_000.times do
      kind = R.rand(3)
      f = pieces.sample(random: R) + %w[%s %5s %.1s %-4s| %c %5c %p %d %f %.3f %+08.2f %.0f %x %e % f].sample(random: R).b + pieces.sample(random: R)
      f += "%s".b + pieces.sample(random: R) if R.rand(2) == 0
      arg = -> { [%w[s a b].sample(random: R) + ":" + hex(pieces.sample(random: R)), "i:#{R.rand(-5..300)}", "r:#{rand_int}/#{[1, 2, 3, 7, 1000, rand_int.abs + 1].sample(random: R)}"].sample(random: R) }
      puts "fmta #{%w[utf8 ascii binary][kind]} #{hex(f)} #{arg[]} #{arg[]}"
    end
    ["%d", "%x", "%s", "%c", "%*d", "%.*f", "%f", "%e", "%p", "%%", "%"].each { |f| ["n", "s:-", "s:31", "s:7a", "f:7ff8000000000000", "f:7ff0000000000000", "i:99999999999", "i:#{2**70}", "i:-1", "r:1/3"].each { |a| puts "fmta utf8 #{hex(f)} #{a} #{a}" } }
  end
end

# Every code point, every pair of bytes, the UTF-8 edge bytes in fours and every three-character ASCII
# symbol: 7 million cases, so it only runs when named.
op("sweep") do
  (0..0x10ffff).each { |c| x = hex([c].pack("U").b); puts "sinspect utf8 #{x}", "sdump utf8 #{x}", "syminspect #{x}", "fmt 2563 i:#{c}" }
  [*0..255].repeated_permutation(2) do |pair|
    x = hex(pair.pack("C*"))
    %w[utf8 ascii binary].each { |e| puts "sinspect #{e} #{x}", "sdump #{e} #{x}" }
    puts "syminspect #{x}", *["%5s%", "%5s|", "%.1s|"].map { "fmt #{hex(_1)} s:#{x}" }, "fmt #{x} i:5"
  end
  edges = [0, 0x24, 0x41, 0x7f, 0x80, 0x8f, 0x90, 0x9f, 0xa0, 0xbf, 0xc0, 0xc1, 0xc2, 0xdf, 0xe0, 0xe1, 0xec, 0xed, 0xee, 0xef, 0xf0, 0xf1, 0xf3, 0xf4, 0xf5, 0xff]
  edges.repeated_permutation(4) { |four| x = hex(four.pack("C*")); puts "sinspect utf8 #{x}", "fmt 252d3673 s:#{x}" }
  [*0x20..0x7e].repeated_permutation(3) { |three| puts "syminspect #{hex(three.pack("C*"))}" }
end

# Every code point through every mapping, and `succ` of every code point, every pair of neighbours and
# every pair of bytes: 11 million cases, so it only runs when named.
op("casesweep") do
  each = ->(&block) { (0..0x10ffff).each { |c| block[hex([c].pack("U").b)] unless (0xd800..0xdfff).cover?(c) } }
  CASE_METHODS.each { |m| each.() { |x| puts "scase #{m} utf8 - #{x}" } }
  each.() { |x| puts "scase downcase utf8 fold #{x}", "scase capitalize utf8 - 61#{x}" }
  CASE_METHODS.each { |m| %w[turkic lithuanian].each { |o| (0..0x2fff).each { |c| puts "scase #{m} utf8 #{o} #{hex([c].pack("U").b)}" } } }
  each.() { |x| puts "ssucc utf8 #{x}" }
  (0..0x10fffe).each { |c| puts "ssucc utf8 #{hex([c, c + 1].pack("U*").b)}" unless (0xd7ff..0xdfff).cover?(c) }
  (0..0x10fffe).each { |c| puts "ssucc utf8 #{hex([c + 1, c].pack("U*").b)}" unless (0xd7ff..0xdfff).cover?(c) }
  ENCODINGS.each { |e| [*0..255].repeated_permutation(2) { |pair| puts "ssucc #{e} #{hex(pair.pack("C*"))}" } }
  ENCODINGS.each { |e| [*0..255].repeated_permutation(2) { |pair| CASE_METHODS.each { |m| puts "scase #{m} #{e} - #{hex(pair.pack("C*"))}" } } }
end

# Every code point in every form, alone and in front of and behind a few others, every pair of combining
# characters and `undump` of every code point: 25 million cases, so it only runs when named.
op("normsweep") do
  each = ->(&block) { (0..0x10ffff).each { |c| block[[c].pack("U")] unless (0xd800..0xdfff).cover?(c) } }
  FORMS.each do |f|
    each.() { |c| x = hex(c.b); puts "snorm #{f} utf8 #{x}", "snormq #{f} utf8 #{x}" }
    each.() { |c| puts "snorm #{f} utf8 #{hex("a\u0301#{c}\u0327".b)}" }
    each.() { |c| puts "snorm #{f} utf8 #{hex("\u1100#{c}\u11a8\u0300".b)}" }
  end
  marks = (UnicodeNormalize::CLASS_TABLE.keys + UnicodeNormalize::COMPOSITION_TABLE.keys.map { _1[1] }).uniq
  marks.repeated_permutation(2) { |a, b| x = hex("e#{a}#{b}".b); puts "snorm nfc utf8 #{x}", "snorm nfd utf8 #{x}", "snormq nfc utf8 #{x}" }
  starts = UnicodeNormalize::COMPOSITION_TABLE.keys.map { _1[0] }.uniq + UnicodeNormalize::DECOMPOSITION_TABLE.keys
  starts.product(UnicodeNormalize::COMPOSITION_TABLE.keys.map { _1[1] }.uniq) { |a, b| puts "snorm nfc utf8 #{hex((a + b).b)}" }
  ENCODINGS.each { |e| [*0..255].repeated_permutation(2) { |pair| puts "snorm nfkc #{e} #{hex(pair.pack("C*"))}" } }
  each.() { |c| puts "sundump utf8 #{hex(c.dump.b)}", "sundump binary #{hex(c.b.dump.b)}" }
  (0..0x110010).each { |c| puts "sundump ascii #{hex("\"\\u{#{c.to_s(16)}}\"")}" }
end

(ONLY.empty? ? GENERATORS.keys - %w[sweep casesweep normsweep] : ONLY).each { GENERATORS.fetch(_1).call }
