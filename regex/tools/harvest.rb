# Builds corpus/harvested.txt from CRuby's own tests: inside each test method or example, every
# pattern is paired with every string literal.
# Usage: ruby regex/tools/harvest.rb RUBY_SOURCE [RECON_BLOOD_FILE] (from the worktree root)
require 'prism'
require 'set'

ruby_src, recon = ARGV
files = [
  'test/ruby/test_regexp.rb',
  *%w[language/regexp core/regexp core/matchdata].flat_map { |d| Dir.glob("spec/ruby/#{d}/**/*.rb", base: ruby_src) },
  *%w[scan gsub match sub split index].flat_map { |m| Dir.glob("spec/ruby/core/string/#{m}_spec.rb", base: ruby_src) },
].sort
PATTERN_CALLS = %i[new compile failcheck check assert_regexp].freeze

class Unit < Prism::Visitor
  attr_reader :patterns, :strings

  def initialize
    @patterns = Set.new
    @strings = Set.new
    super
  end

  def flags(node) = [('i' if node.ignore_case?), ('m' if node.multi_line?), ('x' if node.extended?)].join

  def visit_regular_expression_node(node)
    @patterns << [node.content.gsub('\\/', '/').b, flags(node)]
    super
  end
  alias visit_match_last_line_node visit_regular_expression_node

  def visit_string_node(node)
    @strings << node.unescaped.b
    super
  end

  def visit_call_node(node)
    if PATTERN_CALLS.include?(node.name) && node.arguments&.arguments&.first.is_a?(Prism::StringNode)
      first, second = node.arguments.arguments
      opts = second ? second.slice : ''
      fl = { 'IGNORECASE' => 'i', 'MULTILINE' => 'm', 'EXTENDED' => 'x' }.map { |k, v| v if opts.include?(k) }.join
      @patterns << [first.unescaped.b, fl]
    end
    super
  end
end

class Units < Prism::Visitor
  attr_reader :units

  def initialize
    @units = []
    super
  end

  def add(node)
    u = Unit.new
    node.accept(u)
    @units << u
  end

  def visit_def_node(node) = add(node)

  def visit_call_node(node)
    node.name == :it && node.block ? add(node.block) : super
  end
end

hex = ->(s) { s.empty? ? '-' : s.unpack1('H*') }
lines = Set.new
files.each do |f|
  units = Units.new
  Prism.parse_file(File.join(ruby_src, f)).value.accept(units)
  units.units.each do |u|
    u.patterns.each do |pat, fl|
      ([''] + u.strings.to_a).each { |s| lines << "#{hex[pat]} #{fl.empty? ? '-' : fl} #{hex[s]}" if pat.size + s.size < 4000 }
    end
  end
end
File.write('regex/corpus/harvested.txt', lines.to_a.join("\n") + "\n")
puts "harvested #{lines.size} lines from #{files.size} files"

if recon
  out = File.read(recon, encoding: 'UTF-8').scan(/Case \{ pat: r"(.*?)", hay: "(.*?)" \}/).map do |pat, hay|
    "#{hex[pat.b]} - #{hex[eval(%("#{hay}")).b]}"
  end
  File.write('regex/corpus/recon.txt', out.join("\n") + "\n")
  puts "recon #{out.size} lines"
end
