# The reference side of the probe: the same contract as text/probe/main.blood, answered by CRuby 4.1.0.
#
#   ruby text/reference.rb < input > expected
#   dist/text-probe        < input > actual
#
# One operation per line, fields separated by one space, one output line per input line.
#   HEX   lowercase hex of raw bytes, `-` when empty
#   BITS  the 16 hex digits of an IEEE-754 double, big-endian
#   INT   a decimal integer of any size
# Strings are UTF-8 unless an ENC field (utf8, ascii, binary) says otherwise. A raised exception
# prints `E` and its class. A Rational or Complex prints `R`, a space and the HEX of its inspect. An unknown
# operation or a line that breaks the rules above prints `?`.
#
#   ftos BITS                x.to_s              itos INT RADIX        n.to_s(radix)
#   sinspect ENC HEX         s.inspect           sdump ENC HEX         s.dump
#   syminspect HEX           s.to_sym.inspect
#   stoi HEX RADIX           s.to_i(radix)       stof HEX              s.to_f
#   kint HEX                 Integer(s)          kintb HEX BASE        Integer(s, base)
#   kfloat HEX               Float(s)
#   iop NAME INT INT         a.public_send(name, b)
#   iun NAME INT             a.public_send(name) isqrt INT             Integer.sqrt(a)
#   iround NAME INT DIGITS   a.public_send(name, digits)
#   ipowmod INT INT INT      a.pow(b, m)         icmpf INT BITS        a <=> f, a == f
#   fun NAME BITS            f.public_send(name) fop NAME BITS BITS    f.public_send(name, g)
#   scase NAME ENC OPTS HEX  s.public_send(name, *opts), OPTS being `-` or a comma list of
#                            ascii, turkic, lithuanian and fold
#   scasecmp ENC HEX ENC HEX a.casecmp(b)        scasecmpq ENC HEX ENC HEX  a.casecmp?(b)
#   ssucc ENC HEX            s.succ
#   snorm FORM ENC HEX       s.unicode_normalize(form), FORM being nfc, nfd, nfkc or nfkd
#   snormq FORM ENC HEX      s.unicode_normalized?(form)
#   sgraph ENC HEX           s.grapheme_clusters, `-` when there are none
#   sundump ENC HEX          s.undump
#   stor HEX                 s.to_r as NUM/DEN   krat HEX              Rational(s) as NUM/DEN
#   stoc HEX                 HEX of s.to_c.inspect
#   kcomp HEX                HEX of Complex(s).inspect
#   fmt HEX ARG...           format(fmt, *args), ARG being i:INT, f:BITS, s:HEX or n
#
# With --extra, both sides also print the HEX of an exception's message and answer:
#   fround NAME BITS DIGITS  f.public_send(name, digits)    digits INT BASE   a.digits(base)
#   fdivf INT BITS           a.fdiv(f)                      fdiv BITS BITS    f / g
#   shex HEX                 s.hex                          soct HEX          s.oct
#   ilit HEX                 the literal evaluated          flit HEX          the literal evaluated
#   fmth ENC HEX (HEX ARG)*  format(fmt, {name: arg, ...}) and the result's encoding
#   fmta ENC HEX ARG...      format(fmt, *args) with s:, a: and b: strings (utf8, ascii, binary) and
#                            r:INT/INT rationals, and the result's encoding
#   scaseb NAME ENC OPTS HEX s.public_send("name!", *opts), with any word as an option
#   kratf HEX, kcompf HEX    Rational(s, exception: false), Complex(s, exception: false)
#   cclass ENC HEX           for the first character, 1 or 0 for [[:alnum:]] alpha digit upper lower
#                            space print
# NAME may then be round:even or round:down and FORM any word. `stor` adds the BITS of a Float and
# `sundump` the HEX of the result's encoding name.

abort "reference.rb needs CRuby 4.1.0, this is #{RUBY_DESCRIPTION}" unless RUBY_ENGINE == "ruby" && RUBY_VERSION == "4.1.0"
$VERBOSE = nil
Encoding.default_external = Encoding::UTF_8
Encoding.default_internal = nil

class Malformed < StandardError; end
# Output to print as it is.
Digits = Struct.new(:text)

EXTRA = ARGV.delete("--extra")
ENCODINGS = { "utf8" => Encoding::UTF_8, "ascii" => Encoding::US_ASCII, "binary" => Encoding::BINARY }.freeze
INT_OPS = %w[+ - * / % ** & | ^ << >> <=> == divmod fdiv gcd lcm remainder pow].freeze
INT_UNARY = %w[-@ ~ abs bit_length bit_count to_f].freeze
CASE_METHODS = %w[upcase downcase capitalize swapcase].freeze
CASE_OPTIONS = %w[ascii turkic lithuanian fold].freeze
CLASSES = %w[alnum alpha digit upper lower space].map { /\A[[:#{_1}:]]/ }.freeze
FORMS = %w[nfc nfd nfkc nfkd].freeze
ROUNDINGS = %w[round floor ceil truncate].freeze

def bytes(field, encoding = Encoding::UTF_8)
  return "".dup.force_encoding(encoding) if field == "-"
  raise Malformed unless field.match?(/\A(?:[0-9a-f]{2})+\z/)
  [field].pack("H*").force_encoding(encoding)
end

def bits(field)
  raise Malformed unless field.match?(/\A[0-9a-f]{16}\z/)
  [field].pack("H*").unpack1("G")
end

def int(field)
  raise Malformed unless field.match?(/\A-?[0-9]+\z/)
  field.to_i
end

def name(field, allowed)
  raise Malformed unless allowed.include?(field)
  field
end

def encoding(field) = ENCODINGS.fetch(field) { raise Malformed }

def hex(string) = string.empty? ? "-" : string.unpack1("H*")

def show(value)
  case value
  when Integer then value.to_s
  when Float then [value].pack("G").unpack1("H*")
  when String then hex(value)
  when Digits then value.text
  when true, false then value.to_s
  when nil then "nil"
  when Array then value.map { show(_1) }.join(" ")
  else "R #{hex(value.inspect)}"
  end
end

def ratio(value) = Digits.new("#{value.numerator}/#{value.denominator}#{" #{show(value)}" if EXTRA && value.is_a?(Float)}")

def form(field)
  raise Malformed unless EXTRA || FORMS.include?(field)
  field.to_sym
end

# A rounding name, its receiver and its digit count.
def round_with(field, value, digits)
  how, half = field.split(":", 2)
  raise Malformed if half && !(EXTRA && how == "round" && %w[even down].include?(half))
  name(how, ROUNDINGS)
  half ? value.round(digits, half: half.to_sym) : value.public_send(how, digits)
end

def argument(field)
  return nil if field == "n"
  kind, text = field.split(":", 2)
  raise Malformed unless text
  case kind
  when "i" then int(text)
  when "f" then bits(text)
  when "s" then bytes(text)
  when "a" then EXTRA ? bytes(text, Encoding::US_ASCII) : raise(Malformed)
  when "b" then EXTRA ? bytes(text, Encoding::BINARY) : raise(Malformed)
  when "r"
    raise Malformed unless EXTRA && text.count("/") == 1
    Rational(*text.split("/", -1).map { int(_1) })
  else raise Malformed
  end
end

def case_options(field, any: false)
  return [] if field == "-"
  raise Malformed if field.empty?
  field.split(",", -1).map do |option|
    raise Malformed unless any || CASE_OPTIONS.include?(option)
    option.to_sym
  end
end

def arity(fields, count) = (raise Malformed unless fields.size == count)

def evaluate(op, f)
  case op
  when "ftos" then arity(f, 1); bits(f[0]).to_s
  when "itos" then arity(f, 2); int(f[0]).to_s(int(f[1]))
  when "sinspect" then arity(f, 2); bytes(f[1], encoding(f[0])).inspect
  when "sdump" then arity(f, 2); bytes(f[1], encoding(f[0])).dump
  when "syminspect" then arity(f, 1); bytes(f[0]).to_sym.inspect
  when "scase" then arity(f, 4); name(f[0], CASE_METHODS); bytes(f[3], encoding(f[1])).public_send(f[0], *case_options(f[2]))
  when "scasecmp" then arity(f, 4); bytes(f[1], encoding(f[0])).casecmp(bytes(f[3], encoding(f[2])))
  when "scasecmpq" then arity(f, 4); bytes(f[1], encoding(f[0])).casecmp?(bytes(f[3], encoding(f[2])))
  when "ssucc" then arity(f, 2); bytes(f[1], encoding(f[0])).succ
  when "snorm" then arity(f, 3); bytes(f[2], encoding(f[1])).unicode_normalize(form(f[0]))
  when "snormq" then arity(f, 3); bytes(f[2], encoding(f[1])).unicode_normalized?(form(f[0]))
  when "sgraph" then arity(f, 2); (all = bytes(f[1], encoding(f[0])).grapheme_clusters).empty? ? "" : all
  when "sundump"
    arity(f, 2)
    result = bytes(f[1], encoding(f[0])).undump
    EXTRA ? [result, result.encoding.name] : result
  when "stor" then arity(f, 1); ratio(bytes(f[0]).to_r)
  when "krat" then arity(f, 1); ratio(Rational(bytes(f[0])))
  when "stoc" then arity(f, 1); bytes(f[0]).to_c.inspect
  when "kcomp" then arity(f, 1); Complex(bytes(f[0])).inspect
  when "stoi" then arity(f, 2); bytes(f[0]).to_i(int(f[1]))
  when "stof" then arity(f, 1); bytes(f[0]).to_f
  when "kint" then arity(f, 1); Integer(bytes(f[0]))
  when "kintb" then arity(f, 2); Integer(bytes(f[0]), int(f[1]))
  when "kfloat" then arity(f, 1); Float(bytes(f[0]))
  when "iop" then arity(f, 3); name(f[0], INT_OPS); int(f[1]).public_send(f[0], int(f[2]))
  when "iun" then arity(f, 2); name(f[0], INT_UNARY); int(f[1]).public_send(f[0])
  when "isqrt" then arity(f, 1); Integer.sqrt(int(f[0]))
  when "iround" then arity(f, 3); round_with(f[0], int(f[1]), int(f[2]))
  when "ipowmod" then arity(f, 3); int(f[0]).pow(int(f[1]), int(f[2]))
  when "icmpf" then arity(f, 2); a, x = int(f[0]), bits(f[1]); [a <=> x, a == x]
  when "fun" then arity(f, 2); name(f[0], ["to_i", *ROUNDINGS]); bits(f[1]).public_send(f[0])
  when "fop" then arity(f, 3); name(f[0], %w[divmod % **]); bits(f[1]).public_send(f[0], bits(f[2]))
  when "fmt"
    raise Malformed if f.empty?
    raise Malformed if f[1..].any? { |x| x.start_with?("a:", "b:", "r:") }
    format(bytes(f[0]), *f[1..].map { argument(_1) })
  else
    EXTRA ? evaluate_extra(op, f) : raise(Malformed)
  end
end

def evaluate_extra(op, f)
  case op
  when "scaseb" then arity(f, 4); name(f[0], CASE_METHODS); bytes(f[3], encoding(f[1])).public_send("#{f[0]}!", *case_options(f[2], any: true))
  when "cclass"
    arity(f, 2)
    s = bytes(f[1], encoding(f[0]))
    raise Malformed if s.empty? || !s[0].valid_encoding?
    c = s[0]
    flags = CLASSES.map { |r| c.encoding == Encoding::UTF_8 ? c.match?(r) : c.ascii_only? && c.match?(r) }
    # Symbol#inspect asks what is printable the way methods do; [[:print:]] differs on U+0085.
    flags << (c.ascii_only? ? c.match?(/[[:print:]]/) : c.encoding == Encoding::UTF_8 && "a#{c}".to_sym.inspect == ":a#{c}")
    Digits.new(flags.map { _1 ? "1" : "0" }.join)
  when "kratf" then arity(f, 1); (r = Rational(bytes(f[0]), exception: false)) && ratio(r)
  when "kcompf" then arity(f, 1); Complex(bytes(f[0]), exception: false)&.inspect
  when "fround" then arity(f, 3); round_with(f[0], bits(f[1]), int(f[2]))
  when "digits" then arity(f, 2); int(f[0]).digits(int(f[1]))
  when "fdivf" then arity(f, 2); int(f[0]).fdiv(bits(f[1]))
  when "fdiv" then arity(f, 2); bits(f[0]) / bits(f[1])
  when "shex" then arity(f, 1); bytes(f[0]).hex
  when "soct" then arity(f, 1); bytes(f[0]).oct
  when "ilit", "flit" then arity(f, 1); eval(bytes(f[0]))
  when "fmth"
    raise Malformed if f.size < 2 || f.size.odd?
    hash = f[2..].each_slice(2).to_h { |k, v| [bytes(k).to_sym, argument(v)] }
    result = format(bytes(f[1], encoding(f[0])), hash)
    [result, result.encoding.name]
  when "fmta"
    raise Malformed if f.size < 2
    result = format(bytes(f[1], encoding(f[0])), *f[2..].map { argument(_1) })
    [result, result.encoding.name]
  else raise Malformed
  end
end

# In pieces, because macOS refuses a write of 2 GiB or more.
def flush(output)
  0.step(output.bytesize - 1, 1 << 28) { |at| $stdout.write(output.byteslice(at, 1 << 28)) }
  output.clear
end

$stdin.binmode
$stdout.binmode
output = +""
$stdin.each_line("\n") do |line|
  line.delete_suffix!("\n")
  op, *fields = line.split(/ /, -1) # A " " separator would split on tabs too.
  output << begin
    show(evaluate(op, fields))
  rescue Malformed
    "?"
  rescue SystemExit, Interrupt
    raise
  rescue Exception => e
    EXTRA ? "E #{e.class} #{hex(e.message.b)}" : "E #{e.class}"
  end << "\n"
  if output.bytesize > 1 << 16
    flush(output)
  end
end
flush(output)
