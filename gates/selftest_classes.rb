# Proves the class gate tells a right implementation from a wrong one. Exit 0 only if every expectation holds.
#   ruby gates/selftest_classes.rb [CLASS ...]     (only these classes, normally all)
# The last part shows how dist/blood-ruby scores today. That part is information, not an expectation.
require 'json'
require 'tmpdir'
require 'fileutils'
require 'open3'
require 'rbconfig'

GATE = File.join(__dir__, 'classes.rb')
RUBY = ENV['GATE_RUBY'] || RbConfig.ruby
REAL = ENV['GATE_BIN'] || File.expand_path('../dist/blood-ruby', __dir__)
$stdout.sync = true

@broken = 0
def expect(name, ok, why)
  @broken += 1 unless ok
  puts "#{ok ? 'OK    ' : 'BROKEN'} #{name}: #{why}"
end

Run = Struct.new(:out, :code, :json, :took) do
  def summary = out.lines.last.to_s.chomp
  def why = out.lines.grep(/\Awhy not: /).last.to_s.chomp
  def passed? = code == 0 && summary.end_with?('=> PASS') && json['passed'] == true
  def failed? = code == 1 && summary.include?('=> FAIL') && json['passed'] == false
  def warned? = out.lines.grep(/\ANOT A VALID GATE RESULT: /).size == 2 && out.lines[-2].start_with?('NOT A VALID GATE RESULT: ')
  def crashes = summary[/crashes=(\d+)/, 1].to_i
  # methods the report blames, by any rule
  def blamed = (json['missing'].to_a + json['methods'].to_a.reject { it['good'] && it['stress_differs'].zero? && it['messages'] == it['raised'] }.map { it['id'] }).uniq
end

def gate(klass, bin, *opts)
  report = "#{@tmp}/report#{rand(10**9)}.json"
  t = Process.clock_gettime(Process::CLOCK_MONOTONIC)
  out, st = Open3.capture2e(RUBY, GATE, klass, bin, '--out', report, *opts.map(&:to_s))
  Run.new(out, st.exitstatus, File.exist?(report) ? JSON.parse(File.read(report)) : {}, (Process.clock_gettime(Process::CLOCK_MONOTONIC) - t).round(1))
end

def script(name, text)
  File.write("#{@tmp}/#{name}", text)
  File.chmod(0o755, "#{@tmp}/#{name}")
  "#{@tmp}/#{name}"
end

# CRuby with one thing wrong
def sabotaged(name, ruby)
  File.write("#{@tmp}/#{name}.rb", ruby)
  script(name, "#!/bin/sh\nexec '#{RUBY}' -r'#{@tmp}/#{name}.rb' \"$@\"\n")
end

# name, class, blamed method, what to look for in the "why not" line, the defect
DEFECTS = [
  ['a removed method', 'Set', 'Set#superset?', /1 missing.*Set#superset\?/, 'Set.undef_method(:superset?)'],
  ['a method made private', 'Symbol', 'Symbol#size', /1 missing/, 'Symbol.send(:private, :size)'],
  ['a wrong value for some inputs', 'Symbol', 'Symbol#length', /calls wrong: Symbol#length;/,
   'class Symbol; alias old_length length; def length; old_length > 2 ? old_length + 1 : old_length; end; end'],
  ['a wrong value for some instants', 'Time', 'Time#yday', /calls wrong: Time#yday;/, 'class Time; alias old_yday yday; def yday; old_yday > 59 ? old_yday - 1 : old_yday; end; end'],
  # wrong for exactly one input, the most ordinary one: far above any floor
  ['one ordinary input wrong', 'Math', 'Math.sqrt', /1 ordinary or hand-picked calls wrong: Math\.sqrt;/,
   'module Math; class << self; alias old_sqrt sqrt; def sqrt(x); x.equal?(4) ? 2.5 : old_sqrt(x); end; end; end'],
  ['one ordinary message wrong', 'Array', 'Array#first', /1 ordinary or hand-picked calls wrong: Array#first;|calls wrong: Array#first;/,
   'class Array; alias old_first first; def first(*a, &b); old_first(*a, &b); rescue ArgumentError => e; raise ArgumentError, a == [-1] ? "negative size" : e.message; end; end'],
  ['the wrong encoding', 'String', 'String#center', /calls wrong: String#center;/, 'class String; alias old_center center; def center(*a); old_center(*a).b; end; end'],
  ['a block that is given other values', 'Array', 'Array#each_index', /calls wrong: Array#each_index;/,
   'class Array; alias old_ei each_index; def each_index(&b); b ? old_ei { |i| b.call(size - 1 - i) } : old_ei; end; end'],
  ['the wrong exception class', 'Math', 'Math.sqrt', /calls wrong: Math\.sqrt;/,
   'module Math; class << self; alias old_sqrt sqrt; def sqrt(x); old_sqrt(x); rescue Math::DomainError => e; raise ArgumentError, e.message; end; end; end'],
  ['a wrong message', 'Struct', 'Struct#[]', /calls wrong: Struct#\[\];/,
   'class Struct; alias old_ref []; def [](i); old_ref(i); rescue NameError, IndexError, TypeError => e; raise e.class, "no " + e.message; end; end'],
  ['a receiver changed for no reason', 'Set', 'Set#member?', /calls wrong: Set#member\?;/,
   'class Set; alias old_member member?; def member?(x); found = old_member(x); add(x) unless found || frozen?; found; end; end'],
  ['exit status 101 on one input', 'Set', 'Set#delete', /methods not good: Set#delete;.*crashes/,
   'class Set; alias old_delete delete; def delete(x); exit!(101) if x == 5; old_delete(x); end; end'],
  ['death by signal on one input', 'Struct', 'Struct#dig', /Struct#dig;.*crashes/,
   'class Struct; alias old_dig dig; def dig(*a); Process.kill(:SEGV, $$) if a[0] == :a; old_dig(*a); end; end; trap(:SEGV, "SYSTEM_DEFAULT") rescue nil'],
  ['an early exit with status 0', 'Set', 'Set#reset', /calls wrong: Set#reset;/, 'class Set; def reset; exit!(0); end; end'],
  ['a call that never returns', 'Set', 'Set#disjoint?', /methods not good: Set#disjoint\?/, 'class Set; alias old_disjoint disjoint?; def disjoint?(x); loop {} if size == 3; old_disjoint(x); end; end'],
  ['a wrong value under GC stress only', 'Symbol', 'Symbol#id2name', /change under GC stress: Symbol#id2name/,
   'if ENV["BLOOD_RUBY_GC_STRESS"]; class Symbol; alias old_id id2name; def id2name; size == 1 ? "?" : old_id; end; end; end'],
  ['a crash under GC stress only', 'Set', 'Set#reset', /Set#reset;.*crashes/, 'if ENV["BLOOD_RUBY_GC_STRESS"]; class Set; def reset; exit!(101); end; end; end']
].freeze

# StringIO as somebody in a hurry would write it. Its methods lean on each other and streams are prepared
# with them, so a defect shows in more methods than its own.
# name, methods that have to be blamed at least, a call that has to be among the wrong ones, the defect
STREAMS = [
  ['gets without its limit', %w[gets readline], %(r = StringIO.new("hello")\nr.gets(2)),
   'class StringIO; alias old_gets gets; def gets(*a, **k); a.pop if a.size == 2 || Integer === a[0]; old_gets(*a, **k); end; end'],
  ['write that does not advance pos', %w[write << print puts syswrite], %(r = StringIO.new("hello")\n[r.write("XY"), r.string, r.pos]),
   'class StringIO; alias old_write write; def write(*a); at = pos; n = old_write(*a); self.pos = at; n; end; end'],
  ['a thin fake with five methods', %w[string read write puts gets seek close], %(r = StringIO.new("a\\nb\\n")\nr.gets), <<~'FAKE'],
    Object.send(:remove_const, :StringIO)
    class StringIO
      attr_reader :string
      def initialize(string = +'', mode = nil) = (@string, @at = string, 0)
      def read(n = nil) = @string[@at, n || @string.size].tap { @at += it.size }
      def write(text) = (@string << text.to_s; text.to_s.size)
      def puts(text = '') = (write(text.to_s.chomp + "\n"); nil)
      def gets = @at < @string.size ? @string[@at..][/.*\n?/].tap { @at += it.size } : nil
    end
  FAKE
  ['a copy of the string instead of the string', %w[new write], 's = +"abc"; i = StringIO.new(s); i.string.equal?(s)',
   'class StringIO; alias old_init initialize; def initialize(s = +"", *a, **k); s = s.dup if String === s && !s.frozen?; old_init(s, *a, **k); end; end'],
  ['read(n) in the encoding of the string', %w[read], 'StringIO.new("hello").read(2).encoding',
   'class StringIO; alias old_read read; def read(*a); s = old_read(*a); s.force_encoding(external_encoding) if s && external_encoding; s; end; end'],
  ['a write past the end without zero fill', %w[write], %(r = StringIO.new("abc")\nr.pos = 6; r.write("x"); r.string),
   'class StringIO; alias old_write write; def write(*a); self.pos = string.bytesize if string && pos > string.bytesize && !closed_write?; old_write(*a); end; end']
].freeze

Dir.mktmpdir('selftest') do |dir|
  @tmp = File.realpath(dir)
  every = Open3.capture2(RUBY, GATE, '--classes').first.split
  classes = ARGV.empty? ? every : ARGV
  known = ->(c) { classes.include?(c) }

  puts '-- the reference passes'
  classes.each do |c|
    r = gate(c, RUBY, '--no-sandbox')
    expect "#{c} passes for the reference, unsandboxed", r.passed? && r.json['sandbox'] == false && r.warned? && r.json['ok'] == r.json['calls'], "#{r.summary} (#{r.took}s)"
    lost = r.json['dropped'].to_a.sum { it['count'] }
    expect "#{c} loses few calls, each method keeps some", lost <= r.json['calls'].to_i * 0.03 && r.json['methods'].to_a.none? { it['calls'].zero? },
           "#{lost} dropped of #{lost + r.json['calls'].to_i}, #{(100.0 * r.json['raised'].to_i / r.json['calls'].to_i).round}% raise in CRuby"
    bare = r.json['methods'].to_a.select { it['hand'] < 2 && !it['id'].end_with?(' constants') }.map { it['id'] }
    expect "#{c} has at least two hand-picked calls for every method", bare.empty?, bare.empty? ? "#{r.json['strict']} calls have to be right" : bare.join(', ')
    listing = Open3.capture2(RUBY, GATE, c, '--list').first.lines
    expect "#{c} has a signature for every method", listing.none? { it.include?("\tgeneric") }, "#{listing.size} lines#{listing.grep(/\tgeneric/).map { " #{it.split.first}" }.join}"
  end

  # One fixed seed: how often a defect shows depends on the calls, and some of these are close to the limit.
  puts '-- one defect each'
  DEFECTS.each_with_index do |(name, c, method, why, ruby), i|
    next unless known[c]
    r = gate(c, sabotaged("defect#{i}", ruby), '--no-sandbox', '--timeout', 2, '--seed', 11)
    expect "#{name} (#{method})", r.failed? && r.blamed == [method] && r.why.match?(why), "#{r.why} | blamed: #{r.blamed.join(', ')} | #{r.summary} (#{r.took}s)"
  end

  if known['StringIO']
    puts '-- a StringIO written in a hurry'
    STREAMS.each_with_index do |(name, methods, call, ruby), i|
      r = gate('StringIO', sabotaged("stream#{i}", "require 'stringio'\n#{ruby}"), '--no-sandbox', '--timeout', 2, '--seed', 11)
      spared = methods.reject { r.blamed.include?("StringIO#{it == 'new' ? '.' : '#'}#{it}") }
      found = r.json['failures'].to_a.any? { it['call'].end_with?(call) }
      expect name, r.failed? && spared.empty? && r.crashes.zero? && found, "#{r.summary} blamed: #{r.blamed.size}#{", but not #{spared.join(', ')}" unless spared.empty?}#{', and not for the call it breaks' unless found} (#{r.took}s)"
    end
    r = gate('StringIO', sabotaged('unloadable', "$LOADED_FEATURES.reject! { it.include?('stringio') }; module Kernel; alias old_require require; def require(x) = x == 'stringio' ? raise(LoadError, 'cannot load such file -- stringio') : old_require(x); end"), '--no-sandbox')
    expect 'a BIN that cannot load it fails and does not crash', r.failed? && r.crashes.zero? && r.json['ok'].zero? && r.json['present'].zero? && r.out.include?("note: require 'stringio': LoadError"), r.summary
  end

  if known['Set']
    puts '-- subsets'
    ok = gate('Set', RUBY, '--no-sandbox', '--method', 'add', '--method', '.[]')
    few = gate('Set', RUBY, '--no-sandbox', '--calls', 3)
    bad = gate('Set', sabotaged('subset', DEFECTS[0].last), '--no-sandbox', '--method', 'superset?')
    expect 'a good subset exits 0 and prints SUBSET', [ok, few].all? { it.code == 0 && it.summary.include?('=> SUBSET') && it.json['subset'] }, ok.summary
    expect 'no subset ever prints PASS', [ok, few, bad].none? { it.out.include?('PASS') || it.json['passed'] }, few.summary
    expect 'a bad subset exits 1', bad.code == 1 && bad.failed?, bad.summary
    a, b = Array.new(2) { gate('Set', RUBY, '--no-sandbox', '--seed', 7, '--method', 'add').json.except('seconds') }
    full = gate('Set', RUBY, '--no-sandbox', '--seed', 7)
    expect 'a seed replays the same calls, in a subset too', a == b && full.json['methods'].find { it['id'] == 'Set#add' } == a['methods'][0], "seed 7, #{a['calls']} calls"

    puts '-- routes to CRuby'
    shell = script('exec-ruby', "#!/bin/sh\nexec '#{RUBY}' \"$@\"\n")
    File.write("#{@tmp}/exec.c", "#include <unistd.h>\nint main(int c, char **v) { v[0] = #{RUBY.inspect}; execv(v[0], v); return 1; }\n")
    system('/usr/bin/cc', "#{@tmp}/exec.c", '-o', "#{@tmp}/exec-ruby-c", exception: true)
    { 'a shell script' => shell, 'a compiled program' => "#{@tmp}/exec-ruby-c" }.each do |what, bin|
      free, held = gate('Set', bin, '--no-sandbox'), gate('Set', bin)
      expect "#{what} that execs CRuby passes only without the sandbox", free.passed? && held.failed? && held.json['ok'].zero? && held.json['present'].zero? && held.json['sandbox'] == true, held.summary
    end
    r = gate('Set', RUBY)
    expect 'CRuby itself is refused', r.failed? && r.out.include?('REFUSED: BIN is inside a Ruby install'), r.summary
    r = gate('Set', RUBY, '--bin-env', 'TZ=UTC')
    expect 'the time zone cannot be set for BIN alone', r.code == 2, r.summary
  end

  if File.executable?(REAL)
    puts "-- today's scores of #{REAL} (information only)"
    classes.each do |c|
      r = gate(c, REAL)
      puts "       #{r.summary.empty? ? r.out : r.summary} (#{r.took}s)"
    end
  else
    puts "-- no #{REAL}, run scripts/build.sh to see its scores"
  end
end

puts @broken.zero? ? 'selftest_classes: every expectation holds' : "selftest_classes: #{@broken} BROKEN"
exit @broken.zero?
