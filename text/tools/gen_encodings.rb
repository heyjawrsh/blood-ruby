# Writes text/encodings.blood from CRuby's list of encodings and the character tables in `enc/`.
#   ruby text/tools/gen_encodings.rb [--check]
# Run it with CRuby 4.1.0. RUBY_SOURCE names the source tree at tag v4.1.0; by default .ref/ruby in this
# repository or in its main checkout. With --check nothing is written; it fails when the committed file
# differs from a fresh one.
abort "needs CRuby 4.1.0" unless RUBY_ENGINE == "ruby" && RUBY_VERSION == "4.1.0"
root = File.expand_path("../..", __dir__)
common = File.expand_path(`git -C #{root} rev-parse --git-common-dir`.chomp, root)
SOURCE = [ENV["RUBY_SOURCE"], "#{root}/.ref/ruby", "#{File.dirname(common)}/.ref/ruby"].compact.find { File.directory?(_1) }
abort "no CRuby source tree found, set RUBY_SOURCE" unless SOURCE
ENC = "#{SOURCE}/enc"
LIST = Encoding.list
AMBIENT = %w[locale external filesystem internal].freeze
source = ->(file) { File.read("#{ENC}/#{file}", encoding: "UTF-8").gsub(%r{/\*.*?\*/}m, "") }

# --- What each encoding is built on ----------------------------------------------------------------
declared = {} # name => C file with its `OnigEncodingDefine`
parents = {}
dummies = []
Dir["#{ENC}/*.{c,h}"].sort.each do |path|
  text = source[File.basename(path)]
  text.scan(/OnigEncodingDefine\(\w+, \w+\) = \{\s*\w+,\s*"([^"]+)"/) { declared[$1] = File.basename(path) }
  text.scan(/ENC_REPLICATE\("([^"]+)",\s*"([^"]+)"\)/) { parents[$1] = $2 }
  text.scan(/ENC_DUMMY(?:_UNICODE)?\("([^"]+)"\)/) { dummies << $1 }
end
# These have tables of their own, which CRuby never gets to: it copies the encoding that it finds loaded.
parents.update("Big5-HKSCS" => "Big5", "Big5-UAO" => "Big5")
base = lambda do |name|
  name = parents[name] while parents.key?(name)
  dummies.include?(name) ? "ASCII-8BIT" : name
end

# --- Multibyte encodings as automata ---------------------------------------------------------------
# File, name of its length table, first state, table of trail bytes.
MULTIBYTE = {
  "EucJp" => ["euc_jp.c", "EncLen_EUCJP", 0, nil, "EUC-JP"],
  "Sjis" => ["shift_jis.h", "EncLen_SJIS", 0, "SJIS_CAN_BE_TRAIL_TABLE", "Shift_JIS"],
  "Big5" => ["big5.c", "EncLen_BIG5", 0, "BIG5_CAN_BE_TRAIL_TABLE", "Big5"],
  "Cp949" => ["cp949.c", "EncLen_CP949", 0, "CP949_CAN_BE_TRAIL_TABLE", "CP949"],
  "EucKr" => ["euc_kr.c", "EncLen_EUCKR", 0, nil, "EUC-KR"],
  "EucTw" => ["euc_tw.c", "EncLen_EUCTW", 0, nil, "EUC-TW"],
  "Gb18030" => ["gb18030.c", nil, 0, nil, "GB18030"],
  "Gbk" => ["gbk.c", "EncLen_GBK", 0, "GBK_CAN_BE_TRAIL_TABLE", "GBK"],
  "EmacsMule" => ["emacs_mule.c", "EncLen_EmacsMule", 0, nil, "Emacs-Mule"],
  "Cesu8" => ["cesu_8.c", "EncLen_CESU8", 0, nil, "CESU-8"]
}.freeze
# The bytes that begin a character, where CRuby looks back for them with a macro and not a table.
LEADS = {
  "EucJp" => ->(c) { !c.between?(0xa1, 0xfe) }, "EucTw" => ->(c) { !c.between?(0xa1, 0xfe) },
  "EucKr" => ->(c) { c < 0xa1 || c == 0xff }, "EmacsMule" => ->(c) { c < 0x9e }, "Cesu8" => ->(c) { c & 0xc0 != 0x80 }
}.freeze
LEAD_MACROS = {
  "euc_jp.c" => "((UChar )((c) - 0xa1) > 0xfe - 0xa1)", "euc_tw.c" => "((UChar )((c) - 0xa1) > 0xfe - 0xa1)",
  "euc_kr.c" => "((c) < 0xa1 || (c) == 0xff)", "emacs_mule.c" => "((UChar )(c) < 0x9e)", "cesu_8.c" => "((UChar )((c) & 0xc0) != 0x80)"
}.freeze
LEAD_MACROS.each { |file, body| raise "#{file}: other lead bytes" unless source[file][/^#define \w+_islead\(c\)\s+(.*)$/, 1].strip == body }

numbers = ->(text, name) { text[/\b#{name}\[(?:256)?\] = \{(.*?)\};/m, 1].scan(/0x\h+|\d+/).map { Integer(_1) } }
FAIL, ACCEPT, STATES, CLASSES = 0x80, 0xff, 8, 16
automata = MULTIBYTE.map do |kind, (file, lengths, start, trails, _)|
  text = source[file]
  rows = text[/trans\[\]\[0x100\] = \{(.*?)^\};/m, 1].scan(/\{([^{}]*)\}/).map { |(row)| row.scan(/\b(?:[AF]|\d)\b/) }
  raise "#{kind}: odd table" unless rows.all? { _1.size == 256 }
  # States in the order they are reached, the first one 0.
  reached = [start]
  reached.each { |s| rows[s].grep(/\d/).map(&:to_i).each { |t| reached << t unless reached.include?(t) } }
  raise "#{kind}: too many states" if reached.size > STATES
  columns = (0..255).map { |b| reached.map { |s| { "A" => ACCEPT, "F" => FAIL }[rows[s][b]] || reached.index(rows[s][b].to_i) } }
  length = lengths ? numbers[text, lengths] : nil
  raise "#{kind}: odd lengths" if length && length.size != 256
  trail = trails ? numbers[text, trails] : nil
  # How long a character is that begins with the byte goes into its class as well.
  columns.each_with_index { |c, b| c << (length ? length[b] : 1) }
  kinds = columns.uniq
  # Bits above the class: 0x10 begins a longer character, 0x20 can come later in one or, for the
  # encodings of `LEADS`, begins one, and GB18030's own four kinds.
  gb = kind == "Gb18030" ? text[/GB18030_MAP\[\] = \{(.*?)\};/m, 1].scan(/\bC[124M]\b/).map { %w[C1 C2 C4 CM].index(_1) } : nil
  bytes = (0..255).map do |b|
    value = kinds.index(columns[b])
    value |= 0x10 if length && length[b] > 1
    value |= 0x20 if trail ? trail[b] == 1 : LEADS.key?(kind) && LEADS[kind][b]
    value | (gb ? gb[b] << 6 : 0)
  end
  raise "#{kind}: too many classes" if kinds.size > CLASSES
  nexts = (0...STATES).flat_map { |s| (0...CLASSES).map { |c| s < reached.size && c < kinds.size ? kinds[c][s] : FAIL } }
  valid = lambda do |text|
    state = 0
    text.each_byte do |b|
      state = nexts[state * CLASSES + (bytes[b] & 15)]
      return false if state == FAIL
      state = 0 if state == ACCEPT
    end
    state == 0
  end
  { valid:, bytes:, nexts:, lengths: kinds.map(&:last) + [1] * (CLASSES - kinds.size) }
end

# GB18030 is read backwards with a state machine of its own: for every state the next one by the kind
# of byte, or how far back the character begins (from 0x40 on), and what the start of the text gives.
gb_text = source["gb18030.c"]
back_names = ["S_START"] + gb_text.scan(/^    case (S_\w+):/).flatten.reject { _1 == "S_START" }
offset = ->(code) { 0x40 + (code[/return \(UChar \*\)\(s - (\d)\)/, 1] || (code.include?("return (UChar *)s;") ? 0 : raise(code))).to_i }
back = back_names.flat_map do |name|
  body = gb_text[/^    case #{name}:.*?^      switch.*?^      \}/m]
  cells = {}
  waiting = []
  body.lines.drop(1).each do |line|
    waiting << $1 if line =~ /case (C[124M]):/
    next unless line =~ /return|state = (\w+)/
    target = $1
    waiting.each { |c| cells[c] = target ? back_names.index(target) : offset[line] }
    waiting = []
  end
  %w[C1 C2 C4 CM].map { cells.fetch(_1) }
end
back_ends = back_names.map { |name| offset[gb_text[/^  case #{name}: .*$/]] }

# --- Single-byte encodings -------------------------------------------------------------------------
regenc = File.read("#{ENC}/../regenc.c").gsub(/OnigEncAsciiToLowerCaseTable/, "")
ascii_types = regenc[/OnigEncAsciiCtypeTable\[256\] = \{(.*?)\};/m, 1].scan(/0x\h+/).map(&:hex)
raise "ASCII types" unless ascii_types.size == 256
singles = LIST.map(&:name).select { |n| declared[n] && source[declared[n]] =~ /CtypeTable\[256\]/ && base[n] == n }
single_types = singles.map do |name|
  types = source[declared[name]][/CtypeTable\[256\] = \{(.*?)\};/m, 1].scan(/0x\h+/).map(&:hex)
  raise "#{name}: odd types" unless types.size == 256
  types
end
# Case mapping is asked of CRuby itself. Only sharp s becomes two characters.
SHARP_S = 0xdf
folds = []
turkic = []
single_cases = singles.map.with_index do |name, i|
  chars = (0..255).map { [_1].pack("C").force_encoding(name) }
  byte = ->(s, c) { s.bytesize == 1 ? s.getbyte(0) : c.getbyte(0) }
  upper = chars.map { |c| byte[c.upcase, c] }
  lower = chars.map { |c| byte[c.downcase, c] }
  ascii = ->(s) { s.b.each_byte.first(128) }
  raise "#{name}: other ASCII" unless upper.first(128) == ascii[(0..127).map(&:chr).join.upcase] && lower.first(128) == ascii[(0..127).map(&:chr).join.downcase]
  chars.each_with_index do |c, b|
    sharp = c.upcase.b == "SS"
    raise "#{name}: #{b}" unless sharp ? b == SHARP_S && c.capitalize.b == "Ss" && c.downcase(:fold).b == "ss" && c.swapcase.b == "SS" : [c.upcase, c.downcase, c.downcase(:fold)].all? { _1.bytesize == 1 }
    next if sharp
    raise "#{name}: title #{b}" unless c.capitalize == c.upcase
    raise "#{name}: swap #{b}" unless c.swapcase == (c.downcase == c ? c.upcase : c.downcase)
    fold = c.downcase(:fold).getbyte(0)
    folds << [i, b, fold] unless fold == lower[b]
  end
  # Turkish pairs i with a capital that has a dot too, where there is one.
  dotless, dotted = %w[I i].zip(%i[downcase upcase]).map { |c, m| c.encode("US-ASCII").force_encoding(name).send(m, :turkic).getbyte(0) }
  turkic << [i, dotless, dotted] if dotless > 127 || dotted > 127
  [upper.drop(128), lower.drop(128), chars[SHARP_S].upcase.b == "SS"]
end

# --- For regular expressions -----------------------------------------------------------------------
# `#ifdef NAME` ... `#else` ... `#endif` without nesting, as the compiler sees it.
chosen = ->(text, names) { text.gsub(/^#ifdef (\w+)\n(.*?)(?:^#else\n(.*?))?^#endif.*?\n/m) { names.include?($1) ? $2 : $3.to_s } }
pairs = lambda do |text|
  map = text[/CaseFoldMap\[\] = \{(.*?)^\};/m, 1] or return []
  map.scan(/\{\s*(0x\h+),\s*(0x\h+)\s*\}/).map { |a, b| [a.hex, b.hex] }
end
search_lower = []
single_pairs = singles.flat_map.with_index do |name, i|
  text = source[declared[name]]
  found = pairs[text]
  text = regenc if text.include?("ONIGENC_ISO_8859_1_TO_LOWER_CASE")
  lower = text[/(?:ISO_8859_1|Enc\w+)_ToLowerCaseTable\[256\] = \{(.*?)\};/m, 1]
  if lower
    # Octal escapes of characters.
    table = lower.scan(/'\\(\d{3})'/).map { _1[0].oct }
    raise "#{name}: lower case" unless table.size == 256
    raise "#{name}: lower case of ASCII" unless table.first(128) == (0..127).map { _1.chr.downcase.ord }
    search_lower.concat(table.drop(128))
  else
    raise "#{name}: case without a table" unless found.empty?
    search_lower.concat([*128..255])
  end
  found.map { |a, b| [i, a, b] }
end
single_ess = singles.map { |name| source[declared[name]] =~ /CaseFoldMap, 1,/ ? true : false }
JIS = { "EucJp" => ["euc_jp.c", []], "ShiftJis" => ["shift_jis.h", []], "Windows31j" => ["shift_jis.h", ["ENC_CP932"]] }.freeze
PROPERTIES = %w[Hiragana Katakana Han Latin Greek Cyrillic].freeze
jis_pairs = JIS.map { |_, (file, _)| pairs[source[file]] }
raise "JIS pairs" unless jis_pairs.map(&:size).uniq.size == 1 && jis_pairs[1] == jis_pairs[2]
# What `get_lower_case` and `get_upper_case` add, as `first, last, difference`. They know more letters than the
# pairs, and one does not undo the other.
jis_steps = %w[get_lower_case get_upper_case].map do |function|
  JIS.values.first(2).map do |file, _|
    body = source[file][/^#{function}\(OnigCodePoint code\)\n\{\n(.*?)^\}/m, 1].gsub(%r{/\*.*?\*/}, "")
    ruby = body.gsub(/ONIGENC_IS_IN_RANGE\(code, (\w+), (\w+)\)/, 'code.between?(\1, \2)').gsub("(OnigCodePoint )", "").gsub("int d", "d")
    change = eval("lambda do |code|\n#{ruby.gsub(/\}\s*else if/, "elsif").gsub("{", "").gsub("}", "end")}\nend", binding, file)
    steps = (0x80..0xffff).chunk_while { |a, b| change[a] - a == change[b] - b }.filter_map { |run| [run[0], run[-1], change[run[0]] - run[0]] unless change[run[0]] == run[0] }
    raise "#{file}: #{function}" if steps.empty?
    steps
  end
end
jis_ranges = []
jis_spans = JIS.flat_map do |_, (file, names)|
  text = chosen[source[file], names]
  PROPERTIES.map do |property|
    list = text[/CR_#{property}\[\] = \{(.*?)\};/m, 1].gsub(%r{//.*}, "").scan(/0x\h+|\d+/).map { Integer(_1) }
    raise property unless list.shift * 2 == list.size
    start = jis_ranges.size
    jis_ranges.concat(list)
    "(#{start}, #{jis_ranges.size})"
  end
end

# --- The list --------------------------------------------------------------------------------------
variant = lambda do |name|
  known = { "UTF-8" => "Utf8", "US-ASCII" => "UsAscii", "ASCII-8BIT" => "Binary" }[name]
  return known if known
  words = name.gsub(/(\d)-(\d)/, '\1_\2').split(/-|_(?=[A-Z])/)
  words.map { |w| w = w.downcase if w == w.upcase
    w[0].upcase + w[1..].gsub(/(?<=[a-z])[A-Z]{2,}/, &:capitalize) }.join
end
variants = LIST.map { variant[_1.name] }
raise "one name twice" unless variants.uniq.size == variants.size
UNICODE_KINDS = { "UTF-8" => "Utf8", "UTF-16BE" => "Utf16be", "UTF-16LE" => "Utf16le", "UTF-32BE" => "Utf32be", "UTF-32LE" => "Utf32le" }.freeze
kinds = LIST.map do |e|
  root = base[e.name]
  UNICODE_KINDS[root] || (root == "US-ASCII" ? "UsAscii" : nil) || (root == "Windows-31J" ? "Sjis" : nil) ||
    MULTIBYTE.find { |_, m| m[4] == root }&.first || (singles.include?(root) || root == "ASCII-8BIT" ? "Single" : raise(e.name))
end
LIST.zip(kinds) do |e, kind|
  (i = MULTIBYTE.keys.index(kind)) && 65_536.times do |pair|
    s = [pair].pack("n").force_encoding(e)
    raise "#{e.name}: %04x" % pair unless s.valid_encoding? == automata[i][:valid][s.b]
  end
end
tables = LIST.map { |e| (i = singles.index(base[e.name])) ? i : 0xff }
lengths = LIST.map do |e|
  text = declared[base[e.name]].then { source[_1] }
  text[/OnigEncodingDefine\(\w+, \w+\) = \{\s*\w+,\s*"#{Regexp.escape(base[e.name])}",\s*(\d),\s*(\d),/] ? [$1.to_i, $2.to_i] : raise(e.name)
end
LIST.each_with_index do |e, i|
  raise e.name unless e.ascii_compatible? == (lengths[i][1] == 1 && !e.dummy?)
end
names = Encoding.name_list - AMBIENT
bases = LIST.map { |e| LIST.index(Encoding.find(base[e.name])) }
constants = Encoding.constants.filter_map { |c| (e = Encoding.const_get(c)).is_a?(Encoding) ? [c.to_s, LIST.index(e)] : nil }.sort_by { |c, i| [i, c] }

# CRuby loads most encodings when they are first used, each with the one it is made from. This one has used
# many already, so another looks.
autoloads = IO.popen([RbConfig.ruby, "-e", <<~'RUBY'], &:read).split.map(&:to_i)
  waiting = ->(i) { Encoding.list[i].inspect.end_with?("(autoload)>") }
  with = Encoding.list.each_index.map do |i|
    next [] unless waiting[i]
    IO.popen("-") do |io|
      next io.read.split.map(&:to_i) if io
      before = Encoding.list.each_index.select(&waiting)
      Encoding.list[i].dummy?
      puts before.reject(&waiting)
    end
  end
  puts(with.each_with_index.map { |all, i| all.empty? ? 255 : (all - [i]).max_by { |other| with[other].size } || i })
RUBY
raise "encodings that load" unless autoloads.size == LIST.size && autoloads.count { _1 != 255 } > 40

# --- Output ----------------------------------------------------------------------------------------
wrap = lambda do |items|
  lines = [+"   "]
  items.each do |item|
    lines << +"   " if lines.last.size + item.to_s.size + 2 > 112
    lines.last << " #{item},"
  end
  lines.join("\n")
end
array = ->(doc, name, type, items) { "/// #{doc}\npriv const #{name}: [#{type}; #{items.size}] = [\n#{wrap[items]}\n]\n" }
hex = ->(items) { items.map { format("0x%02x", _1) } }
quote = ->(s) { "\"#{s}\"" }
out = +<<~HEAD
  // Generated by text/tools/gen_encodings.rb from the encodings of CRuby 4.1.0 and the sources in its enc/.
  // Do not edit. The character tables come from Onigmo (NOTICE.md).
  namespace ruby.text

  /// The encoding tag of a string, in the order of `Encoding.list`. The bytes need not be valid in it.
  @derive(Copy, Eq, std.arena.Ordinal)
  pub enum Encoding {
  #{variants.map { |v| "    #{v}" }.join("\n")}
  }

  pub const Encoding.COUNT: u64 = #{LIST.size}

  /// How an encoding splits bytes into characters.
  @derive(Copy, Eq, std.arena.Ordinal)
  priv enum CharKind {
  #{MULTIBYTE.keys.map { |k| "    #{k}" }.join("\n")}
      /// Every byte is a character.
      Single
      /// Only bytes below 0x80 are.
      UsAscii
      Utf8
      Utf16be
      Utf16le
      Utf32be
      Utf32le
  }

HEAD
out << array["`Encoding#name`.", "ENCODING_NAMES", "str", LIST.map { quote[_1.name] }] << "\n"
out << array["How each encoding reads.", "ENCODING_KINDS", "CharKind", kinds.map { "CharKind.#{_1}" }] << "\n"
out << array["The longest and shortest character: `max * 16 + min`.", "ENCODING_LENGTHS", "u8", hex[lengths.map { |a, b| a * 16 + b }]] << "\n"
out << array["`Encoding#dummy?`.", "ENCODING_DUMMIES", "bool", LIST.map(&:dummy?)] << "\n"
out << array["The encoding in `list` that CRuby made each one from: the characters are the same.", "ENCODING_BASES", "u8", bases] << "\n"
out << array["What CRuby loads before it uses an encoding for the first time: 0xff for nothing, because it is\n/// there from the start, or the encoding it is made from, or itself.", "ENCODING_AUTOLOADS", "u8", autoloads] << "\n"
out << array["Row of the single-byte tables, or 0xff for ASCII only.", "ENCODING_ROWS", "u8", tables] << "\n"
out << "/// Every name that stands for an encoding, in the order of `Encoding.name_list`.\n"
out << "pub const ENCODING_NAME_LIST: [(str, u8); #{names.size}] = [\n#{wrap[names.map { |n| "(#{quote[n]}, #{LIST.index(Encoding.find(n))})" }]}\n]\n\n"
out << "/// The constants of `Encoding` that are encodings.\n"
out << "pub const ENCODING_CONSTANTS: [(str, u8); #{constants.size}] = [\n#{wrap[constants.map { |n, i| "(#{quote[n]}, #{i})" }]}\n]\n\n"
out << array["By multibyte kind and byte: the class of the byte in the low half. 0x10 begins a longer character.\n/// 0x20 can come later in one, or for the kinds without such bytes among ASCII, begins one. The top two\n/// bits are GB18030's own.", "MULTIBYTE_BYTES", "u8", hex[automata.flat_map { _1[:bytes] }]] << "\n"
out << array["By multibyte kind, state and class: the next state, 0x80 for no character, 0xff for a whole one.", "MULTIBYTE_NEXT", "u8", hex[automata.flat_map { _1[:nexts] }]] << "\n"
out << array["By multibyte kind and class: the length of a character that begins with such a byte.", "MULTIBYTE_LENGTHS", "u8", automata.flat_map { _1[:lengths] }] << "\n"
out << array["GB18030 read backwards, by state and kind of byte: the next state, or 0x40 and the distance to the head.", "GB18030_BACK", "u8", hex[back]] << "\n"
out << array["The same at the start of the text.", "GB18030_BACK_ENDS", "u8", hex[back_ends]] << "\n"
out << array["Onigmo's character types of ASCII, one bit for each.", "ASCII_TYPES", "u16", hex[ascii_types.first(128)]] << "\n"
out << array["The same for all bytes of each single-byte encoding. Windows-1251 differs in ASCII too.", "SINGLE_TYPES", "u16", hex[single_types.flatten]] << "\n"
out << array["Upper case of the upper half.", "SINGLE_UPPER", "u8", hex[single_cases.flat_map { _1[0] }]] << "\n"
out << array["Lower case of the upper half.", "SINGLE_LOWER", "u8", hex[single_cases.flat_map { _1[1] }]] << "\n"
out << array["Whether 0xdf is a sharp s, whose upper case is two letters.", "SINGLE_SHARP_S", "bool", single_cases.map { _1[2] }] << "\n"
out << "/// Row, byte and its folded form, where that is not the lower case.\n"
out << "priv const SINGLE_FOLDS: [(u8, u8, u8); #{folds.size}] = [\n#{wrap[folds.map { |f| "(#{f.join(", ")})" }]}\n]\n\n"
out << "/// Row, i without a dot and capital I with one, for `:turkic`.\n"
out << "priv const SINGLE_TURKIC: [(u8, u8, u8); #{turkic.size}] = [\n#{wrap[turkic.map { |f| "(#{f.join(", ")})" }]}\n]\n"

out << "\n/// Row, capital and small letter for searches that ignore case. Two capitals can share a small one.\n"
out << "pub const SINGLE_PAIRS: [(u8, u8, u8); #{single_pairs.size}] = [\n#{wrap[single_pairs.map { |f| "(#{f.join(", ")})" }]}\n]\n\n"
out << array["The upper half in lower case, as searches compare it.", "SINGLE_SEARCH_LOWER", "u8", hex[search_lower]] << "\n"
out << array["Whether a search that ignores case takes 0xdf and `ss` for the same.", "SINGLE_PAIRS_SHARP_S", "bool", single_ess] << "\n"
out << "/// Capital and small letters above ASCII: EUC-JP, then Shift_JIS.\n"
out << "priv const JIS_PAIRS: [[(u16, u16); #{jis_pairs[0].size}]; 2] = [\n" + jis_pairs.first(2).map { |l| "    [\n#{wrap[l.map { |a, b| format("(0x%x, 0x%x)", a, b) }]}\n    ],\n" }.join + "]\n\n"
out << "/// What to add to a letter of EUC-JP or Shift_JIS for its small or its big form: first, last, difference.\n"
at = 0
spans = jis_steps.map { |files| files.map { |steps| "(#{at}, #{at += steps.size})" } }
out << "priv const JIS_STEP_SPANS: [[(u8, u8); 2]; 2] = [#{spans.map { "[#{_1.join(", ")}]" }.join(", ")}]\n\n"
out << "/// Small forms, then big ones. `JIS_STEP_SPANS` says where those of an encoding are.\n"
out << "priv const JIS_STEPS: [(u16, u16, i8); #{at}] = [\n#{wrap[jis_steps.flatten(2).map { |a, b, d| format("(0x%x, 0x%x, %d)", a, b, d) }]}\n]\n\n"
out << "/// The properties #{PROPERTIES.join(", ")} of EUC-JP, Shift_JIS and Windows-31J: from and to in `JIS_RANGES`.\n"
out << "priv const JIS_SPANS: [(u16, u16); #{jis_spans.size}] = [\n#{wrap[jis_spans]}\n]\n\n"
out << array["Their `first, last` pairs.", "JIS_RANGES", "u32", hex[jis_ranges]]

path = File.expand_path("../encodings.blood", __dir__)
if ARGV.include?("--check")
  abort "text/encodings.blood is not what text/tools/gen_encodings.rb writes" unless File.exist?(path) && File.read(path) == out
else
  File.write(path, out)
end
