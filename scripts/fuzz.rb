# Calls every method of some values with every kind of argument, in CRuby and in dist/blood-ruby, and
# shows for each method how many calls differ, with the first one.
#   $(mise where ruby@4.1.0)/bin/ruby scripts/fuzz.rb '[3, 1, 2]' '[]'
# METHODS="fetch dig" in the environment tries only those, and then shows every difference.
require "open3"
require "tempfile"

abort "needs Ruby 4.1.0, this is #{RUBY_VERSION}" unless RUBY_VERSION == "4.1.0"
abort "give one or more Ruby expressions" if ARGV.empty?

# Random, dangerous, endless, or about the process and not the value.
skip = %i[
  display object_id __id__ hash instance_eval instance_exec class_eval class_exec module_eval module_exec method methods
  public_methods private_methods protected_methods singleton_methods instance_methods public_instance_methods private_instance_methods
  public_send send __send__ define_singleton_method extend remove_const remove_method undef_method alias_method define_method attr
  attr_accessor attr_reader attr_writer include prepend refine freeze shuffle shuffle! sample tap then yield_self subclasses
  const_source_location constants ancestors instance_variable_set remove_instance_variable remove_class_variable instance_variables
  class_variable_set const_set singleton_class public private protected module_function private_class_method public_class_method
  private_constant public_constant deprecate_constant autoload set_temporary_name cycle lazy step pack
]
# CRuby runs out of memory or time on these with large numbers.
large = %i[bytes << >> ** pow * ljust rjust center digits ceildiv [] permutation combination repeated_permutation repeated_combination product]
two = %i[[] []= slice slice! insert first last index rindex fill fetch store values_at dig pow clamp between? round delete each_slice split]

# Converts to anything, and makes garbage while it does: finds natives that hold on to a value without
# rooting it.
loud = <<~'RUBY'
  class Loud
    include Comparable
    def initialize(n = 1) = @n = n
    def n = @n
    def to_int = Array.new(3) { @n }[0]
    def to_str = ["b", @n].map(&:to_s).join
    def to_s = "loud" + to_str
    def inspect = "Loud(" + to_str + ")"
    def to_ary = [@n, "x" * 3, Object].map { |item| item }
    def to_hash = { @n => "y" * 3 }
    def to_proc = proc { |*items| [items.size, "z" * 3] }
    def hash = [@n].map { |n| n }[0].hash
    def eql?(other) = Loud === other && [other.n].map { |n| n }[0] == @n
    def ==(other) = eql?(other)
    def <=>(other) = Loud === other ? [@n].map { |n| n <=> other.n }[0] : nil
    def coerce(other) = [other, Array.new(2) { @n }[1]]
  end
RUBY
eval(loud, TOPLEVEL_BINDING)

arguments = [
  "0", "1", "-1", "3", "2**63 - 1", "-2**63", "2**64", "1.5", "Float::NAN", "-1e30", "nil", '"b"', '""', ":a", "true", "[1, 2]", "[]",
  "{a: 1}", "1..2", "Object", "Comparable", "3r", "2i", "Object.new", "Loud.new", "Loud.new(2)",
]
big = [4, 5, 6, 9]
# For pairs, these only: all of them would take minutes.
few = ["0", "1", "-1", "2**63 - 1", "-2**63", "1.5", "nil", '"b"', "1..2", "Loud.new", "Loud.new(2)"].map { |a| arguments.index(a) }

program = +"$VERBOSE = nil\nARGUMENTS = [#{arguments.map { |a| "-> { #{a} }" }.join(", ")}]\n"
program << loud << <<~'RUBY'
  def show(value) = (text = value.inspect; text.size > 200 ? text[0, 200] : text)

  def try(name, receiver, method, *args)
    print "\n@@", name, " ", method, " ", args.join(" "), "\n"
    value = receiver.call
    result = value.public_send(method, *args.map { |i| ARGUMENTS[i].call })
    print show(result), " (then self is ", show(value), ")"
  rescue StandardError, NotImplementedError, SystemStackError => e
    print e.class, ": ", e.message
  end
RUBY
ARGV.each do |code|
  methods = ENV["METHODS"]&.split&.map(&:to_sym) || (eval(code).public_methods - skip).sort
  methods.each do |m|
    all = arguments.each_index.to_a
    all -= big if large.include?(m)
    calls = [[]] + all.map { |i| [i] }
    calls += (all & few).product(all & few) if two.include?(m)
    calls.each { |args| program << "try(#{[code.inspect, "-> { #{code} }", m.inspect, *args].join(", ")})\n" }
  end
end

ours = File.expand_path("../dist/blood-ruby", __dir__)
Results = Struct.new(:calls, :status)
run = lambda do |command, stress|
  file = Tempfile.create("fuzz")
  file.write(program)
  file.close
  out, _, status = Open3.capture3({ "BLOOD_RUBY_GC_STRESS" => stress }, command, "-W0", file.path)
  File.delete(file.path)
  # Addresses are never the same.
  calls = out.b.gsub(file.path.b, "FILE").gsub(/0x\h{8,}/n, "0x0").split("\n@@".b).drop(1).to_h { |part| part.split("\n", 2) }
  Results.new(calls, status)
end
right, plain, stressed = run.(RbConfig.ruby, "0"), run.(ours, "0"), run.(ours, "1")

shown = lambda do |call|
  *receiver, method, numbers = call.rpartition(/ \S+ (?=[\d ]*\z)/n).then { |a, b, c| [a, b.strip, c.split] }
  "#{receiver.first}.#{method}(#{numbers.map { |i| arguments[i.to_i] }.join(", ")})"
end
wrong = right.calls.reject { |call, result| plain.calls[call] == result }
wrong.group_by { |call, _| call[/ (\S+) [\d ]*\z/n, 1] }.sort_by { |_, calls| -calls.size }.each do |method, calls|
  puts "#{method}: #{calls.size}"
  calls.first(ENV["METHODS"] ? calls.size : 1).each do |call, result|
    puts "  #{shown.(call)}", "    CRuby: #{result[0, 200].inspect[1..-2]}", "    ours:  #{plain.calls[call].to_s[0, 200].inspect[1..-2]}"
  end
end
puts "#{right.calls.size} calls, #{wrong.size} differ"
[["plain", plain], ["with GC stress", stressed]].each do |name, results|
  next if results.status.success? && results.calls.size == right.calls.size
  puts "CRASHED #{name}: #{results.status}, after #{results.calls.size} calls, in #{shown.(results.calls.keys.last.to_s)}"
end
puts "DIFFERENT with GC stress: #{shown.(plain.calls.find { |call, result| stressed.calls[call] != result }&.first.to_s)}" if plain.calls != stressed.calls
