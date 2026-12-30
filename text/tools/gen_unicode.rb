# Writes text/unicode.blood from CRuby's Unicode headers.
#   ruby text/tools/gen_unicode.rb PATH_TO_RUBY_SOURCE [--check]
# The source tree must be at tag v4.1.0. With --check nothing is written; it fails when the committed
# file differs from a fresh one.
root = ARGV.fetch(0)
unicode_c = File.read("#{root}/enc/unicode.c")
names = File.read("#{root}/enc/unicode/18.0.0/name2ctype.h")
folds = File.read("#{root}/enc/unicode/18.0.0/casefold.h")

# --- Character classes ---------------------------------------------------------------------------
# CRuby asks `EncUNICODE_ISO_8859_1_CtypeTable` below U+0100 and `CodeRanges` above.
latin1 = unicode_c[/ISO_8859_1_CtypeTable\[256\] = \{(.*?)\};/m, 1].scan(/0x\h+/).map(&:hex)
raise "Latin-1 table" unless latin1.size == 256

def runs(points) = points.slice_when { |a, b| b != a + 1 }.map { |r| [r.first, r.last] }

# Bit numbers from ONIGENC_CTYPE_* in onigmo.h.
CLASSES = { "Alpha" => 1, "Digit" => 4, "Lower" => 6, "Print" => 7, "Space" => 9, "Upper" => 10, "Alnum" => 13 }.freeze
ranges = CLASSES.to_h do |name, bit|
  body = names[/static const OnigCodePoint CR_#{name}\[\] = \{(.*?)\};/m, 1]
  body = names[/static const OnigCodePoint #{names[/^#define CR_#{name} (CR_\w+)$/, 1]}\[\] = \{(.*?)\};/m, 1] unless body
  numbers = body.gsub(%r{/\*.*?\*/}m, "").scan(/0x\h+|\d+/).map { Integer(_1) }
  raise name unless numbers.shift * 2 == numbers.size
  high = numbers.each_slice(2).flat_map { |a, b| b < 256 ? [] : [[[a, 256].max, b]] }
  low = runs((0..255).select { latin1[_1][bit] == 1 })
  low.last[1] = high.shift[1] if low.last && low.last[1] == 255 && high.first && high.first[0] == 256
  [name, low + high]
end
members = ->(name) { ranges.fetch(name).flat_map { |a, b| [*a..b] } }
raise "alphanumeric is not letters and digits" unless members["Alnum"] == (members["Alpha"] | members["Digit"]).sort
ranges.delete("Alnum")

# --- Case mapping --------------------------------------------------------------------------------
FLAGS = { "U" => 1 << 0, "D" => 1 << 1, "ST" => 1 << 2, "SU" => 1 << 3, "SL" => 1 << 4, "F" => 1 << 5, "IT" => 1 << 6 }.freeze
U, D, ST, SU, SL, F, IT = FLAGS.values
Entry = Struct.new(:flags, :count, :special, :codes)

read_table = lambda do |name|
  folds[/#{name}\[\] = \{(.*?)^\};/m, 1].scan(/\{0x(\h+), \{([^{}]+), \{([^{}]+)\}\}\}/).to_h do |from, info, codes|
    parts = info.split("|")
    special = parts.grep(/\AI\((\d+)\)\z/) { $1.to_i }.first
    [from.hex, Entry.new(parts.sum { FLAGS.fetch(_1, 0) }, parts.first.to_i, special, codes.scan(/0x\h+/).map(&:hex))]
  end
end
FOLD = read_table["CaseFold_11_Table"]
UNFOLD = read_table["CaseUnfold_11_Table"]
SPECIALS = folds[/CaseMappingSpecials\[\] = \{(.*?)^\};/m, 1].scan(/(?:L\((\d)\)\|)?0x(\h+)/).map { |n, c| [n.to_i, c.hex] }

# What `onigenc_unicode_case_map` makes of a character above ASCII, or nil when it leaves it alone.
def map(code, flags)
  return (flags & (D | F)).zero? ? nil : [0x69, 0x307] if code == 0x130
  return (flags & U).zero? ? nil : [0x49] if code == 0x131
  title = flags & ST != 0
  if (entry = FOLD[code])
    return [code + 0x10d0 - 0x1c90] if title && code.between?(0x1c90, 0x1cbf)
    return if title && entry.flags & IT != 0
    both = flags & entry.flags
    return if both.zero?
    return entry.codes.first(entry.count) if (both & (ST | IT | SU | SL)).zero?
    at = entry.special
    skip = -> { at += SPECIALS[at][0] }
    copy = -> { SPECIALS[at, SPECIALS[at][0]].map(&:last) }
    if entry.flags & IT != 0
      return copy[] if flags & (U | D) == U | D
      skip[]
    end
    if entry.flags & ST != 0
      return copy[] if title
      skip[]
    end
    skip[] if entry.flags & SL != 0 && flags & SL == 0
    copy[]
  elsif (entry = UNFOLD[code])
    return if title && entry.flags & IT != 0
    both = flags & entry.flags
    both.zero? ? nil : [entry.codes[both & ST == 0 ? 0 : 1]]
  end
end

MODES = [U | SU, D | SL, U | ST | SU, U | D | SU | SL, F].freeze
rows = (FOLD.keys | UNFOLD.keys | [0x130, 0x131]).select { _1 >= 0xb5 }.sort.filter_map do |code|
  results = MODES.map { map(code, _1) }
  raise format("U+%04X maps to itself", code) if results.include?([code])
  [code, results] if results.any?
end
# A step is a distance to the mapped character, or `SEQUENCE + index` into SEQUENCES.
sequences = []
SEQUENCE = 0x200000
starts = Hash.new { |h, k| h[k] = sequences.size.tap { sequences.push(k.size, *k) } }
rows.map! { |code, results| [code, results.map { |r| r.nil? ? 0 : r.size == 1 ? r[0] - code : SEQUENCE + starts[r] }] }
# Join neighbours that map alike: `[first, last, gap, steps...]`. Upper and lower case taking turns is
# the most common run, so it has a gap of its own, PAIRS.
PAIRS = -1
UPPER = [0, 1, 0, 1, 1].freeze
LOWER = [-1, 0, -1, -1, 0].freeze
groups = []
steps_of = rows.to_h
rows.each do |code, steps|
  last = groups.last
  next if last && code <= last[1]
  if steps == UPPER && steps_of[code + 1] == LOWER
    if last && last[2] == PAIRS && last[1] == code - 1
      last[1] = code + 1
    else
      groups << [code, code + 1, PAIRS, 0, 0, 0, 0, 0]
    end
    next
  end
  if last && last[3..] == steps && steps.max < SEQUENCE &&
     last[2] != PAIRS && (last[2].zero? ? (gap = code - last[1]) <= 2 : (gap = last[2]) == code - last[1])
    last[1] = code
    last[2] = gap
  else
    groups << [code, code, 0, *steps]
  end
end

# --- Output --------------------------------------------------------------------------------------
out = +<<~T
  // Generated by text/tools/gen_unicode.rb from enc/unicode/18.0.0 and enc/unicode.c of CRuby 4.1.0.
  // Do not edit. Unicode data: Copyright (c) Unicode, Inc., under the Unicode License v3 (NOTICE.md).
  namespace ruby.text

T
flat = lambda do |name, type, numbers, doc, per|
  "/// #{doc}\npriv const #{name}: [#{type}; #{numbers.size}] = [\n" +
    numbers.each_slice(per).map { |row| "    #{row.join(", ")},\n" }.join + "]\n"
end
hex = ->(n) { format("0x%x", n) }
ranges.each do |name, list|
  out << flat["#{name.upcase}_RANGES", "u32", list.flatten.map(&hex), "The characters of class #{name.downcase}, as sorted `first, last` pairs.", 12] << "\n"
end
out << flat["CASE_GROUPS", "i32", groups.flatten, <<~T.gsub("\n", "\n/// ").chomp("\n/// "), 8] << "\n"
  Runs of characters above ASCII that change case alike, eight numbers each: the first and last
  character, the gap between them (`0` for a run of one, `-1` when upper and lower case take turns,
  starting with upper), then the steps for `upcase`, `downcase`, the first character of `capitalize`,
  `swapcase` and `:fold`. A step is `0` for no change, the distance to the new character, or
  [[SEQUENCE_BASE]] plus an index into [[CASE_SEQUENCES]].
T
out << "/// Steps from here on stand for several characters.\npriv const SEQUENCE_BASE: i32 = #{SEQUENCE}\n\n"
out << flat["CASE_SEQUENCES", "u32", sequences.map(&hex), "Mappings to several characters: a count, then the characters.", 12]

path = File.expand_path("../unicode.blood", __dir__)
if ARGV.include?("--check")
  abort "text/unicode.blood is stale: run text/tools/gen_unicode.rb" unless File.binread(path) == out.b
else
  File.binwrite(path, out)
end
