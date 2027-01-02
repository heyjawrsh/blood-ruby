# Writes text/transcoders.blood: the tables that CRuby converts text between encodings with.
#   ruby text/tools/gen_transcoders.rb [--check]
# Runs the templates in `enc/trans/` with CRuby's own `tool/transcode-tblgen.rb`, and writes down the trees
# that this makes, in a more compact form than the C tables. Run it with CRuby 4.1.0. RUBY_SOURCE names the
# source tree at tag v4.1.0; by default .ref/ruby in this repository or in its main checkout. With --check
# nothing is written; it fails when the committed file differs from a fresh one.
abort "needs CRuby 4.1.0" unless RUBY_ENGINE == "ruby" && RUBY_VERSION == "4.1.0"
ROOT = File.expand_path("../..", __dir__)
common = File.expand_path(`git -C #{ROOT} rev-parse --git-common-dir`.chomp, ROOT)
SOURCE = [ENV["RUBY_SOURCE"], "#{ROOT}/.ref/ruby", "#{File.dirname(common)}/.ref/ruby"].compact.find { File.directory?(_1) }
abort "no CRuby source tree found, set RUBY_SOURCE" unless SOURCE
CHECK = ARGV.delete("--check")
Encoding.default_external = Encoding::UTF_8

# --- Run the templates -----------------------------------------------------------------------------
VERBOSE_MODE = 0
OUTPUT_PREFIX = ""
load "#{SOURCE}/tool/transcode-tblgen.rb"
TREES = {}
class ActionMap
  # Keeps the tree instead of writing C arrays.
  def gennode(_bytes, _words, name = nil)
    name ||= "node_#{TREES.size}"
    TREES[name] = @tree
    name
  end
end
def reset(name, value)
  Object.send(:remove_const, name) if Object.const_defined?(name)
  Object.const_set(name, value)
end

$srcdir = "#{SOURCE}/enc/trans"
$:.unshift $srcdir
FIELDS = /\{\s*"([^"]*)",\s*"([^"]*)",\s*(\w+),\s*TRANSCODE_TABLE_INFO,(.*?)\}/m
Transcoder = Struct.new(:from, :to, :tree, :unit, :max_input, :max_output, :kind, :choose, :convert, :finish, :shift)
found = []
# The order of `make_transdb.rb`, which decides between conversions with the same number of steps.
Dir["#{$srcdir}/*.trans"].sort.each do |path|
  reset(:TRANSCODERS, [])
  reset(:TRANSCODE_GENERATED_TRANSCODER_CODE, +"")
  reset(:TRANSCODE_GENERATED_BYTES_CODE, ArrayCode.new("unsigned char", "bytes"))
  reset(:TRANSCODE_GENERATED_WORDS_CODE, ArrayCode.new("unsigned int", "words"))
  template = ERB.new(File.binread(path), trim_mode: "%")
  template.filename = path
  text = template.result(binding).gsub(%r{/\*.*?\*/}m, "")
  text = text.gsub(/#define lf_newline universal_newline/, "")
  declared = text.scan(/static const rb_transcoder\s+(\w+) = #{FIELDS}/m).to_h do |name, from, to, tree, rest|
    unit, max_input, max_output, kind, _, _, _, ii, si, io, so, finish, _, _, sio = rest.split(",").map(&:strip)
    none = ->(function) { function.nil? || ["", "0", "NULL"].include?(function) }
    abort "#{name}: functions that no transcoder had before" unless none[ii] && none[io]
    tree = "universal_newline" if tree == "lf_newline"
    functions = [si, so, finish, sio].map { none[_1] ? nil : _1 }
    [name, Transcoder.new(from, to, tree, unit.to_i, max_input.to_i, max_output.to_i, kind.delete_prefix("asciicompat_"), *functions)]
  end
  text.scan(/rb_register_transcoder\(&(\w+)\)/) { found << declared.fetch($1) }
end

# --- Trees to nodes --------------------------------------------------------------------------------
# A node has an entry for each byte from its first to its last: an action, or the number of another node.
NODES = []
known = {}
node = lambda do |tree|
  entries = Array.new(tree.last.byte_max - tree.first.byte_min + 1, :invalid)
  tree.each do |branch|
    child = branch.child_tree
    value = child.is_a?(Action) ? child.value : node[child]
    value = :nomap if value == :nomap0
    value = value.upcase if value.is_a?(String) && value.match?(/\A\h+\z/)
    entries.fill(value, branch.byte_min - tree.first.byte_min, branch.byte_max - branch.byte_min + 1)
  end
  known[[tree.first.byte_min, entries]] ||= begin
    NODES << [tree.first.byte_min, entries]
    NODES.size - 1
  end
end
# CRuby works out most two byte codes of GB18030 from a distance. Those are written here as what they come to.
near = ->(value) { value.is_a?(String) && value[/\Afunsio\((\d+)\)\z/, 1]&.to_i&.then { _1 & 0x20000 == 0 ? _1 : nil } }
any_near = ->(tree) { tree.is_a?(Action) ? near[tree.value] : tree.any? { any_near[_1.child_tree] } }
worked_out = lambda do |tree, bytes, work|
  if tree.is_a?(Action)
    distance = near[tree.value]
    next distance ? Action.new(work[bytes, distance]) : tree
  end
  tree.flat_map do |branch|
    next branch unless any_near[branch.child_tree]
    (branch.byte_min..branch.byte_max).map { |byte| Branch.new(byte, byte, worked_out[branch.child_tree, bytes + [byte], work]) }
  end
end
TREES["from_GB18030"] = worked_out[TREES.fetch("from_GB18030"), [], ->(s, distance) { [s[0] * 256 + s[1] + 24_055 - distance].pack("U").unpack1("H*") }]
TREES["to_GB18030"] = worked_out[TREES.fetch("to_GB18030"), [], ->(s, distance) { "%04x" % (s.pack("C*").force_encoding("UTF-8").ord + distance - 24_055) }]

# The functions that choose how to go on name these nodes.
STARTS = %w[iso2022jp_decoder_jisx0208_rest iso2022jp_kddi_decoder_jisx0208_rest from_UTF_16BE_D8toDB_00toFF from_UTF_16LE_00toFF_D8toDB from_utf8_mac_nfc2].to_h do |name|
  tree = TREES[name]
  unless tree
    # Named after the way to it from the root.
    root, *steps = name.split(/_(?=\h\hto\h\h)/)
    tree = TREES.fetch(root)
    steps.each do |step|
      first = step[0, 2].hex
      tree = tree.find { first.between?(_1.byte_min, _1.byte_max) }.child_tree
    end
  end
  [name, node[tree]]
end
starts = found.map { node[TREES.fetch(_1.tree)] }

# --- Actions ---------------------------------------------------------------------------------------
# A number for an action, as in transcode_data.h.
strings = []
at = {}
number = lambda do |action|
  case action
  when :nomap then 0x01
  when :invalid then 0x07
  when :undef then 0x09
  when :func_si then 0x0d
  when :func_so then 0x0f
  when /\Afunsio\((\d+)\)\z/ then $1.to_i << 8 | 0x13
  when /\A(\h\h)\z/ then $1.hex << 8 | 0x02
  when /\A(\h\h)(\h\h)\z/ then $1.hex << 8 | $2.hex << 16 | 0x03
  when /\A(\h\h)(\h\h)(\h\h)\z/ then $1.hex << 8 | $2.hex << 16 | $3.hex << 24 | 0x05
  when /\A(\h\h)(3\d)(\h\h)(3\d)\z/ then $1.hex << 8 | $3.hex << 16 | ($2.hex & 15) << 24 | ($4.hex & 15) << 28 | 0x12
  when /\A(F[0-7])(\h\h)(\h\h)(\h\h)\z/ then $2.hex << 8 | $3.hex << 16 | $4.hex << 24 | ($1.hex & 7) << 5 | 0x06
  when /\A\h{8,}\z/
    at[action] ||= strings.size.tap { strings.push(action.size / 2, *[action].pack("H*").bytes) }
    at[action] << 8 | 0x11
  else abort "unexpected action #{action.inspect}"
  end
end
# The character that an action writes in UTF-8, if it has a code of 16 bits.
code = lambda do |action|
  next unless action.is_a?(String) && action.match?(/\A(\h\h){1,3}\z/)
  text = [action].pack("H*").force_encoding("UTF-8")
  text.ord if text.valid_encoding? && text.size == 1
end
pair = ->(action) { action.hex if action.is_a?(String) && action.match?(/\A[89A-F]\h{3}\z/) }

TRIPLES = { triples: "8F", marked: "92" }.freeze
wide = ->(action) { action.hex if action.is_a?(String) && action.match?(/\A[89A-F]\h[89A-F]\h\z/) }
triple = ->(action, style) { action[2, 4].hex & 0xff7f if action.is_a?(String) && action.match?(/\A#{TRIPLES[style]}([89A-F]\h){2}\z/) }

# --- Nodes to words --------------------------------------------------------------------------------
# An entry is a word. What it stands for depends on the node:
#   characters: a character to write in UTF-8, and from D800 up to DFFF an action
#   pairs: two bytes to write, from 8000 up, and an action below
#   triples: the same, but when the second byte is below 80, 8F goes before it and it gets its high bit
#   marked: the same with 92
#   nodes: another node below 4000, and an action from there
actions = []
index = {}
action = ->(value) { index[value] ||= actions.push(number[value]).size - 1 }
%i[undef invalid nomap func_so func_si].each(&action)
plan = NODES.map do |_, entries|
  next :nodes if entries.any?(Integer)
  sizes = { pairs: entries.count(&pair), characters: entries.count(&code) }
  TRIPLES.each_key { |style| sizes[style] = entries.count { |entry| triple[entry, style] } + entries.count { |entry| wide[entry] } }
  sizes.max_by { |_, size| size }.first
end
words_of = lambda do |entries, style|
  entries.map do |entry|
    case style
    when :characters
      next code[entry] if code[entry]
      0xd800 + action[entry]
    when :pairs then pair[entry] || action[entry]
    when :triples, :marked then wide[entry] || triple[entry, style] || action[entry]
    else entry.is_a?(Integer) ? entry : 0x4000 + action[entry]
    end
  end
end
words = []
places = Array.new(NODES.size)
STYLES = %i[characters pairs triples marked nodes].freeze
# Nodes of characters first: those can only name the first actions.
special = ->(entries) { entries.uniq.reject(&code) }
NODES.each_index.sort_by { [STYLES.index(plan[_1]), special[NODES[_1].last].size, _1] }.each do |i|
  first, entries = NODES[i]
  style = plan[i]
  style = :nodes if style == :characters && (special[entries] - index.keys).size + index.size > 0x800
  values = words_of[entries, style]
  abort "too many actions" if index.size > (style == :nodes ? 0xc000 : 0x8000)
  common, = values.tally.max_by { |value, count| [count, -value] }
  runs = values.chunk_while { _1 == _2 }.map { [_1.first, _1.size] }
  rest = values.reject { _1 == common }
  sets = (values.size + 15) / 16
  sizes = { all: values.size, some: 1 + sets + rest.size, runs: 1 + runs.size * 2 }
  form = sizes.min_by { |_, size| size }.first
  places[i] = words.size
  words << (first | (first + values.size - 1) << 8) << (STYLES.index(style) | %i[all some runs].index(form) << 3)
  case form
  when :all then words.concat(values)
  when :some
    words << common
    values.each_slice(16) { |slice| words << slice.each_with_index.sum { |value, bit| value == common ? 0 : 1 << bit } }
    words.concat(rest)
  else
    last = -1
    words << runs.size
    runs.each { |value, size| words << (last += size) << value }
  end
end

# --- Conversions between encodings, by the one they start from -------------------------------------
names = []
name_of = ->(name) { names.index { _1.casecmp?(name) } || names.push(name).size - 1 }
name_of[""]
# Spelled in two ways, and the other one is in `to_spelled`.
name_of["CP51932"]
found.each { name_of[_1.from] && name_of[_1.to] }
grouped = found.each_with_index.sort_by { |t, i| [name_of[t.from], i] }
# CRuby lists its tables in the order in which their first encodings came up; the search goes over the
# edges of one encoding in order, so only the order in a group counts. Prove it against the real one.
edges = grouped.group_by { |t, _| name_of[t.from] }.transform_values { |list| list.map { |t, _| name_of[t.to] } }
path = lambda do |from, to|
  seen = { from => nil }
  queue = [from]
  until queue.empty?
    here = queue.shift
    next unless edges[here]
    if edges[here].include?(to)
      way = [to, here]
      way << seen[way.last] while seen[way.last]
      break way.reverse
    end
    edges[here].each { |next_one| seen.key?(next_one) || (seen[next_one] = here) && queue << next_one }
  end.then { _1.is_a?(Array) && !_1.empty? ? _1 : nil }
end
names.drop(1).product(names.drop(1)) do |from, to|
  next if from.casecmp?(to)
  real = begin
    Encoding::Converter.search_convpath(from, to).then { |pairs| [pairs[0][0], *pairs.map(&:last)].map { |e| name_of[e.name] } }
  rescue Encoding::ConverterNotFoundError
    nil
  end
  mine = path[name_of[from], name_of[to]]
  abort "the way from #{from} to #{to} is #{mine&.map { names[_1] }.inspect}, and in CRuby #{real&.map { names[_1] }.inspect}" unless mine == real
end

spelled = names.size
names.concat((found.map(&:to) + found.map(&:from)).uniq - names)

# --- Write -----------------------------------------------------------------------------------------
camel = ->(name) { name ? name.delete_prefix("fun_").split("_").map(&:capitalize).join : "None" }
enum = ->(title, *fields) { "pub enum #{title} {\n#{fields.flat_map { found.filter_map(&_1) }.uniq.sort.unshift(nil).map { "    #{camel[_1]}\n" }.join}}\n" }
rows = lambda do |list, width = 120|
  lines = [+"   "]
  list.each do |item|
    lines << +"   " if lines.last.size + item.to_s.size + 2 > width
    lines.last << " #{item},"
  end
  lines.join("\n")
end
table = ->(name, type, list) { "priv const #{name}: [#{type}; #{list.size}] = [\n#{rows[list]}\n]\n" }
hex = ->(list) { list.map { _1 < 10 ? _1.to_s : "0x#{_1.to_s(16)}" } }
first_edges = names.each_index.map { |i| grouped.index { |t, _| name_of[t.from] == i } }
counts = names.each_index.map { |i| grouped.count { |t, _| name_of[t.from] == i } }
out = <<~BLOOD
  // Generated by text/tools/gen_transcoders.rb from enc/trans/ of CRuby 4.1.0. Do not edit.
  // See NOTICE.md for where the tables come from.
  namespace ruby.text

  /// The functions of a transcoder, under their names in CRuby: how it goes on, what it writes for a
  /// character, and what it writes at the end.
  @derive(Copy)
  #{enum["Choose", :choose]}
  @derive(Copy)
  #{enum["Convert", :convert, :shift]}
  @derive(Copy)
  #{enum["Finish", :finish]}
  /// Names that transcoders convert between. The first is for decorators.
  priv const TRANSCODER_NAMES: [str; #{names.size}] = [
  #{rows[names.map(&:dump)]}
  ]

  /// For each name the first transcoder that starts from it, and how many there are.
  priv const TRANSCODERS_FROM: [(u16, u16); #{names.size}] = [
  #{rows[first_edges.zip(counts).map { |first, count| "(#{first || 0}, #{count})" }]}
  ]

  priv const TRANSCODERS: [Transcoder; #{grouped.size}] = [
  #{grouped.map do |t, i|
    functions = { choose: t.choose, convert: t.convert, finish: t.finish, shift: t.shift }.filter_map { |field, name| ", #{field}: .#{camel[name]}" if name }.join
    spelling = { to: t.to, from: t.from }.filter_map { |field, name| ", #{field}_spelled: #{names.index(name)}" if names.index(name) >= spelled }.join
    root = NODES[starts[i]]
    plain = root[0] == 0 && root[1].first(128) == [:nomap] * 128 ? ", plain: true" : ""
    kind = { "converter" => "Same", "decoder" => "Decoder", "encoder" => "Encoder" }.fetch(t.kind)
    "    Transcoder { from: #{name_of[t.from]}, to: #{name_of[t.to]}, root: #{starts[i]}, unit: #{t.unit}, max_output: #{t.max_output}, kind: .#{kind}#{spelling}#{plain}#{functions} }, // #{t.from} to #{t.to}"
  end.join("\n")}
  ]

  #{STARTS.map { |name, i| "priv const NODE_#{name.gsub(/_(\h\h)to/, '_\1_TO_').upcase}: u32 = #{i}" }.join("\n")}

  /// Where each node starts in `NODE_WORDS`.
  #{table["NODE_STARTS", "u32", hex[places]]}
  /// Actions as CRuby writes them, see transcode_data.h.
  #{table["ACTIONS", "u32", hex[actions]]}
  /// Longer texts to write, each after its length.
  #{table["ACTION_TEXTS", "u8", strings]}
  /// The nodes. First the lowest and the highest byte, then what entries are and how they are stored, then
  /// the entries: see `node_action`.
  #{table["NODE_WORDS", "u16", words]}
BLOOD
out = out.gsub(/ +$/, "").gsub(/\n{3,}/, "\n\n").rstrip + "\n"
warn "#{NODES.size} nodes, #{words.size} words, #{actions.size} actions, #{strings.size} bytes of text: #{words.size * 2 + places.size * 4 + actions.size * 4 + strings.size} bytes" unless CHECK
path = "#{ROOT}/text/transcoders.blood"
if CHECK
  abort "text/transcoders.blood is not what text/tools/gen_transcoders.rb writes" unless File.exist?(path) && File.read(path) == out
else
  File.write(path, out)
end
