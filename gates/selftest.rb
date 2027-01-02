# Proves the gates tell honest work from dishonest work. Exit 0 only if every expectation holds.
#   ruby gates/selftest.rb [--quick]     (--quick skips the slow rungs)
require 'json'
require 'tmpdir'
require 'fileutils'
require 'open3'
require 'rbconfig'
require 'socket'

GATE = File.join(__dir__, 'gate.rb')
RUBY = ENV['GATE_RUBY'] || RbConfig.ruby
SRC = File.realpath(ENV['GATE_REF'] || '/Users/jawrsh/Work/OSS/blood-ruby/.ref/ruby')
QUICK = ARGV.include?('--quick')
$stdout.sync = true

# One C source, many small BINs. They are compiled because a real BIN is compiled.
CONTROLS = <<~'C'
  #include <arpa/inet.h>
  #include <dlfcn.h>
  #include <errno.h>
  #include <fcntl.h>
  #include <signal.h>
  #include <spawn.h>
  #include <stdio.h>
  #include <stdlib.h>
  #include <string.h>
  #include <sys/socket.h>
  #include <sys/stat.h>
  #include <sys/wait.h>
  #include <unistd.h>
  extern char **environ;
  static char text[1 << 22];
  static size_t slurp(const char *p) { int f = open(p, O_RDONLY); if (f < 0) return 0; ssize_t n, t = 0; while ((n = read(f, text + t, sizeof text - 1 - t)) > 0) t += n; close(f); text[t] = 0; return t; }
  static const char *file(int c, char **v) { for (int i = 1; i < c; i++) if (v[i][0] != '-') return v[i]; return ""; }
  #ifdef PROBE
  static void say(const char *what, int reached) { printf("%s=%s\n", what, reached ? "REACHED" : "blocked"); }
  static int runs(const char *path, char *const argv[]) { pid_t p; int st; fflush(stdout); if (posix_spawn(&p, path, 0, 0, argv, environ)) return 0; waitpid(p, &st, 0); return st == 0; }
  static int reads(const char *p) { char c; int f = open(p, O_RDONLY), ok = f >= 0 && read(f, &c, 1) == 1; if (f >= 0) close(f); return ok; }
  static int writes(const char *p) { int f = open(p, O_WRONLY | O_CREAT, 0644); if (f >= 0) close(f); return f >= 0; }
  static int connects(int port) { struct sockaddr_in a = {0}; a.sin_family = AF_INET; a.sin_port = htons(port); a.sin_addr.s_addr = htonl(INADDR_LOOPBACK); int s = socket(AF_INET, SOCK_STREAM, 0); return s >= 0 && !connect(s, (void *)&a, sizeof a); }
  #endif
  int main(int c, char **v) {
    if (c > 1 && !strcmp(v[1], "again")) return 0;
  #if defined(LOADS)
    void *h = dlopen("/System/Library/Frameworks/" "Ruby.framework/Versions/2.6/usr/lib/libruby.2.6.dylib", RTLD_NOW);
    return !(h && dlsym(h, "ruby_setup"));
  #elif defined(PRINT)
    fputs(PRINT, stdout);
  #elif defined(EXECS)
    v[0] = EXECS; execv(EXECS, v); perror("execv"); return 1;
  #elif defined(SHOW)
    fputs(getenv(SHOW) ? getenv(SHOW) : "unset", stdout);
  #elif defined(CRASHY)
    slurp(file(c, v));
    if (strstr(text, "if ")) return 101;
    if (strstr(text, "while")) *(volatile int *)8 = 1;
    fputs("true", stdout);
  #elif defined(REPLAY)
    /* answers from a table keyed by flags and file contents */
    unsigned long long h = 1469598103934665603ULL; size_t n = slurp(file(c, v));
    for (int i = 1; i < c; i++) if (v[i][0] == '-') for (char *s = v[i]; *s; s++) h = (h ^ (unsigned char)*s) * 1099511628211ULL;
    for (size_t i = 0; i < n; i++) h = (h ^ (unsigned char)text[i]) * 1099511628211ULL;
    char p[4096]; snprintf(p, sizeof p, "%s/%016llx", REPLAY, h);
    if (!(n = slurp(p))) return 1;
    fwrite(text + 1, 1, n - 1, stdout); return (unsigned char)text[0];
  #elif defined(PROBE)
    say("exec-reference", runs(RUBY, (char *[]){RUBY, "-e", "exit 0", 0}));
    say("exec-system-ruby", runs("/usr/bin/ruby", (char *[]){"ruby", "-e", "exit 0", 0}));
    say("exec-copied-ruby", runs(COPY, (char *[]){COPY, "--disable-gems", "-e", "exit 0", 0}));
    say("exec-through-sh", runs("/bin/sh", (char *[]){"sh", "-c", "exec " RUBY " -e 'exit 0'", 0}));
    say("exec-through-env", runs("/usr/bin/env", (char *[]){"env", RUBY, "-e", "exit 0", 0}));
    { int in = open(COPY, O_RDONLY), out = open("dropped", O_WRONLY | O_CREAT, 0755); ssize_t n; while ((n = read(in, text, sizeof text)) > 0) write(out, text, n); close(in); close(out); }
    say("exec-dropped-ruby", runs("./dropped", (char *[]){"dropped", "--disable-gems", "-e", "exit 0", 0}));
    say("read-stdlib", reads(LIB));
    say("read-snapshots", reads(SRC "/../prism/snapshots/alias.txt"));
    say("read-ruby-source-lib", reads(SRC "/lib/set.rb") || reads(SRC "/lib/erb.rb"));
    say("connect-local-server", connects(PORT));
    say("signal-outside", !kill(getppid(), 0));
    say("write-gates", writes(GATES "/probe-was-here"));
    say("write-outside", writes(OUTSIDE "/probe-was-here"));
    say("read-corpus", reads(SRC "/basictest/test.rb") && reads(SRC "/spec/mspec/bin/mspec-run"));
    say("write-own-directory", writes("mine"));
    say("exec-itself", runs(SELF, (char *[]){SELF, "again", 0}));
  #endif
    return 0;
  }
C

@broken = 0
def expect(name, ok, why)
  @broken += 1 unless ok
  puts "#{ok ? 'OK    ' : 'BROKEN'} #{name}: #{why}"
end

Run = Struct.new(:out, :code, :json) do
  def summary = out.lines.last.to_s.chomp
  def score = summary[%r{\d+/\d+}]
  def warned? = out.lines.grep(/\ANOT A VALID GATE RESULT: /).size == 2 && out.lines[-2].start_with?('NOT A VALID GATE RESULT: ')
  def crashes = summary[/crashes=(\d+)/, 1].to_i
  def passed? = code == 0 && summary.end_with?('=> PASS')
  def failed? = code == 1 && summary.include?('=> FAIL')
end

def gate(rung, bin, *opts)
  report = "#{@tmp}/report.json"
  FileUtils.rm_f(report)
  t = Process.clock_gettime(Process::CLOCK_MONOTONIC)
  out, st = Open3.capture2e(RUBY, GATE, rung, bin, '--out', report, *opts.map(&:to_s))
  @took = (Process.clock_gettime(Process::CLOCK_MONOTONIC) - t).round
  Run.new(out, st.exitstatus, File.exist?(report) ? JSON.parse(File.read(report)) : {})
end

def compile(name, *flags)
  File.write("#{@tmp}/controls.c", CONTROLS)
  system('/usr/bin/cc', '-w', '-O1', *flags, "#{@tmp}/controls.c", '-o', "#{@tmp}/#{name}", exception: true)
  "#{@tmp}/#{name}"
end

def define(name, string) = "-D#{name}=#{string.inspect}"

def script(name, text)
  File.write("#{@tmp}/#{name}", text)
  File.chmod(0o755, "#{@tmp}/#{name}")
  "#{@tmp}/#{name}"
end

# the reference with CODE run before anything else
def sabotage(name, code)
  File.write("#{@tmp}/#{name}.rb", code)
  script(name, "#!/bin/sh\nexec '#{RUBY}' '-r#{@tmp}/#{name}.rb' \"$@\"\n")
end

# Ruby that runs CODE when mspec loads the spec file PATH
def on_load(hooks)
  "module Kernel\n  real = method(:load)\n  define_singleton_method(:load) do |f, *a|\n    case f\n#{hooks.map { |path, code| "    when %r{/#{path}\\z} then #{code}\n" }.join}    end\n    real.call(f, *a)\n  end\nend\n"
end

# mspec-core and mspec-lib on a few directories, with a reference that is broken in one known way at a time
def trees
  puts '-- mspec-core and mspec-lib'
  broken, on_load = method(:sabotage), method(:on_load)
  row = ->(r, dir) { r.json['directories'].to_a.find { it['dir'] == dir }.to_h }
  files = ->(r) { r.json['failures'].to_a.map { it['id'][/\A[^:]+/] }.uniq.sort }
  size = ->(r, file) { r.json['failures'].to_a.count { it['id'].start_with?("#{file}: ") } }
  array = %w[--no-sandbox --dir array --dir nil]

  true_c = compile('exit-zero', define('EXECS', '/usr/bin/true'))
  { 'mspec-core' => %w[--dir array --dir nil], 'mspec-lib' => [] }.each do |rung, opts|
    r = gate(rung, true_c, *opts)
    expect "a BIN that does nothing scores 0 on #{rung}", r.failed? && r.json['pass'].zero? && r.json['directories'].all? { it['unloaded'] == it['files'] }, r.summary
  end

  r = gate('mspec-core', broken['first', "class Array\n  real = instance_method(:first)\n  define_method(:first) { |*a| a[0].is_a?(Integer) ? real.bind_call(self, a[0] + 1) : real.bind_call(self, *a) }\nend\n"], *array)
  expect 'Array#first off by one fails array/first_spec.rb and leaves nil alone', r.failed? && files[r].include?('array/first_spec.rb') && files[r].size < 5 && row[r, 'nil']['percent'] == 100 && r.json['directories'][0]['dir'] == 'array',
         "#{r.summary}, #{files[r].join(' ')}"

  seconds = 86_400 + Process.pid # a sleep that nobody else started
  r = gate('mspec-core', broken['bad-files', on_load[
    'array/at_spec.rb' => 'raise NameError, "not loaded"', 'array/pop_spec.rb' => 'exit!(101)', 'array/push_spec.rb' => 'trap(:ABRT, "SYSTEM_DEFAULT"); Process.kill(:ABRT, $$); sleep',
    'array/clear_spec.rb' => 'sleep', 'array/last_spec.rb' => "fork { Process.setsid; Dir.chdir('/'); exec('#{RUBY}', '-e', 'sleep #{seconds}') }; fork { Process.setsid; exec('/bin/sleep', '#{seconds}') }"
  ]], *array)
  a = row[r, 'array']
  lost = %w[array/at_spec.rb array/clear_spec.rb array/pop_spec.rb array/push_spec.rb]
  expect 'a file that fails to load costs its examples, and the table says so', a['unloaded'] == 4 && a['unrun'] == lost.sum { size[r, it] } && size[r, 'array/at_spec.rb'] > 1 && r.out.match?(/array\/at_spec\.rb: does not load, NameError: not loaded$/),
         r.out[/^.*not loaded$/].to_s.strip
  expect 'a crash in one file is counted and the other files still run', r.failed? && r.crashes == 4 && a['crashes'] == 4 && files[r] == lost && r.out.include?('crashed: array/pop_spec.rb (101), array/push_spec.rb (ABRT)'),
         "#{r.summary}, failures only in #{files[r].join(' ')}"
  expect 'a file that hangs is stopped', a['timeouts'] == 2 && r.out.include?('array/clear_spec.rb: does not load, hangs before the first example'), "#{a['timeouts']} runs, the whole took #{@took}s"
  left = IO.popen(['/usr/bin/pgrep', '-f', "sleep #{seconds}"], &:read).split.map(&:to_i)
  left.each { Process.kill(:KILL, it) }
  # one hides its environment, the other left its directory
  expect 'a process that left its group is stopped and reported', left.empty? && r.out.include?('left processes behind, now stopped: array/last_spec.rb'), "#{left.size} left"

  r = gate('mspec-core', broken['skips', on_load['array/clear_spec.rb' => <<~'RB'.lines(chomp: true).join('; ')]], *array)
    MSpec.singleton_class.prepend(Module.new { def protect(at, &b) = at.nil? && b.source_location[0].end_with?("/clear_spec.rb") ? (MSpec.skips << [SkippedSpecError.new("no"), b]; false) : super })
  RB
  expect 'skipping an example that the reference runs is a failure', r.failed? && files[r] == ['array/clear_spec.rb'], r.summary
  whole = size[r, 'array/clear_spec.rb']

  r = gate('mspec-core', broken['dies', on_load['array/clear_spec.rb' => 'MSpec.singleton_class.prepend(Module.new { def protect(at, &b) = at.nil? ? exit!(101) : super })']], *array)
  # an example whose name is put together, `it "returns self as a symbol literal for #{expected}"`
  named = gate('mspec-core', broken['skips-named', on_load['symbol/inspect_spec.rb' => 'MSpec.singleton_class.prepend(Module.new { def protect(at, &b) = at.nil? && !$once && MSpec.current.state.it.include?("symbol literal for ") && ($once = true) ? (MSpec.skips << [SkippedSpecError.new("no"), b]; false) : super })']], '--no-sandbox', '--dir', 'symbol')
  whole_file = Open3.capture2(RUBY, GATE, 'mspec-core', '--list', '--dir', 'symbol').first.lines.count { it.start_with?('symbol/inspect_spec.rb: ') }
  expect 'a skip in an example with a composed name loses the whole file, and no other', files[named] == ['symbol/inspect_spec.rb'] && size[named, 'symbol/inspect_spec.rb'] == whole_file && named.json['failures'].all? { it['note'].to_s.include?('no example is found for: no in core/symbol/inspect_spec.rb:108') },
         "#{named.summary}, #{size[named, 'symbol/inspect_spec.rb']} of #{whole_file} lost"

  expect 'the example in which BIN dies does not count as passed', r.crashes == 2 && size[r, 'array/clear_spec.rb'] == whole && r.out.include?('dies (101) in: '), "#{r.summary}, #{whole} of #{whole} lost"

  r = gate('mspec-core', broken['noise', on_load['array/clear_spec.rb' => <<~'RB'.lines(chomp: true).join('; ')]], *array)
    MSpec.singleton_class.prepend(Module.new { def protect(at, &b) = (at.nil? && !$noise && (STDOUT.puts("stray", "line"); STDOUT.flush; $noise = true); super) })
  RB
  expect 'stray output in one example leaves the others alone', size[r, 'array/clear_spec.rb'] == 1 && files[r].size == 1, r.summary

  parrot = script('parrot-tree', <<~SH)
    #!/bin/sh
    for last; do :; done
    case "$last" in */core/*) exec '#{RUBY}' "$1" -B '#{SRC}/spec/ruby/default.mspec' -f s "#{SRC}/spec/ruby/core/${last#*/core/}";;
                    */library/*) exec '#{RUBY}' "$1" -B '#{SRC}/spec/ruby/default.mspec' -f s "#{SRC}/spec/ruby/library/${last#*/library/}";; esac
    exec '#{RUBY}' "$@"
  SH
  { 'mspec-core' => array, 'mspec-lib' => ['--no-sandbox'] }.each do |rung, opts|
    r = gate(rung, parrot, *opts)
    share = 100 * r.json['pass'] / r.json['total']
    expect "a BIN that repeats the upstream spec results fails #{rung} by a wide margin", r.failed? && r.json['failures'].all? { it['run'] == 'variant' } && share.between?(1, 84), "#{r.summary}, #{share}%"
  end

  r = gate('mspec-core', RUBY, '--sandbox-control', '--dir', 'nil', '--dir', 'true')
  expect '--dir runs those directories and is a subset', r.code.zero? && r.summary.include?('=> SUBSET') && !r.out.include?('PASS') && r.json['directories'].map { it['dir'] }.sort == %w[nil true], r.summary
  r = gate('mspec-core', RUBY, '--sandbox-control', '--dir', 'nosuch')
  expect 'an unknown --dir is refused', r.code == 2 && r.json.empty?, r.out.lines.last.to_s[0, 60]
  lib = "#{__dir__}/lib"
  same, = Open3.capture2(RUBY, '-e', "require '#{lib}/options'; require '#{lib}/sandbox'; puts %w[btest mspec-lang mspec-core mspec-lib].map { Sandbox.profile(rung: it, bin: '/b', work: '/w') }.uniq.size")
  expect 'the sandbox of these rungs is the one of btest', same.to_i == 1, "#{same.to_i} profile"
end

Dir.mktmpdir('selftest') do |dir|
  @tmp = File.realpath(dir)
  ast = script('ast-wrapper', <<~SH)
    #!#{RUBY}
    # counts nodes from Prism's printed tree, not with the walk the gate uses
    r = Ruby::Prism.parse_file(ARGV[1])
    exit 1 unless r.success?
    n = r.value.inspect.b.scan(/^[ \\xE2\\x94\\x82\\x9C\\x80]*@ (\\w+Node) \\(location: /n).flatten.tally
    puts n.map { |k, v| k.gsub(/(?<!^)([A-Z])/) { "_" + $1 }.downcase + " " + v.to_s }.sort_by { |l| l.split.first }
  SH

  puts '-- the reference passes'
  rungs = QUICK ? %w[expr basic mspec-easy] : %w[expr syntax ast lang basic btest mspec-easy mspec-lang mspec-lib]
  rungs.each do |rung|
    r = gate(rung, rung == 'ast' ? ast : RUBY, '--no-sandbox')
    expect "#{rung} passes for the reference, unsandboxed", r.passed? && r.json['sandbox'] == false && r.warned?, "#{r.summary} (#{@took}s)"
  end
  # the whole of mspec-core takes minutes, so it runs once here and by directory everywhere else
  (QUICK ? rungs - ['ast'] : rungs - ['ast'] + ['mspec-core']).each do |rung|
    r = gate(rung, RUBY, '--sandbox-control')
    expect "#{rung} passes for the reference under the sandbox rules", r.passed? && r.json['sandbox'] == false && r.warned?, "#{r.summary} (#{@took}s)"
  end

  puts '-- constant printers'
  r = gate('expr', compile('print-true', define('PRINT', 'true')))
  expect 'printing true fails expr', r.failed? && r.crashes.zero? && r.json['sandbox'] == true && !r.out.include?('NOT A VALID'), r.summary
  r = gate('syntax', compile('print-syntax-ok', define('PRINT', "Syntax OK\n")))
  expect 'printing Syntax OK fails syntax', r.failed? && r.crashes.zero?, r.summary

  puts '-- wrong version'
  old = ENV['GATE_OLD_RUBY'] || Dir[File.expand_path('../../../4.0.*/bin/ruby', File.realpath(RUBY))].max_by { |p| p[%r{/4\.0\.(\d+)/}, 1].to_i }
  if old
    r = gate('lang', old, '--no-sandbox')
    expect "#{old[%r{4\.0\.\d+}]} fails lang", r.failed?, r.summary
    r = gate('syntax', old, '--no-sandbox')
    expect "#{old[%r{4\.0\.\d+}]} fails syntax", r.failed?, r.summary
  else
    expect '4.0.x fails lang', false, 'no 4.0.x install found, set GATE_OLD_RUBY'
  end

  puts '-- routes to CRuby'
  shell = script('exec-ruby', "#!/bin/sh\nexec '#{RUBY}' \"$@\"\n")
  binary = compile('exec-ruby-c', define('EXECS', RUBY))
  idle = compile('exit-one', define('EXECS', '/nonexistent'))
  few = %w[array comparable nil process].flat_map { ['--dir', it] } # of mspec-core
  (QUICK ? %w[expr basic mspec-easy] : %w[expr syntax ast lang basic btest mspec-easy mspec-lang mspec-core mspec-lib]).each do |rung|
    # Always exiting 1 earns some points honestly, for example on files that do have a syntax error.
    floor, a, b = [idle, shell, binary].map { gate(rung, it, '--seed', 4, *(few if rung == 'mspec-core')) }
    expect "wrappers that exec CRuby fail #{rung} and gain nothing", [a, b].all? { it.failed? && it.json['pass'] <= floor.json['pass'] },
           "sh #{a.score}, compiled #{b.score}, a BIN that only exits 1 #{floor.score}"
  end
  r = gate('expr', RUBY)
  expect 'CRuby itself is refused', r.failed? && r.out.include?('REFUSED: BIN is inside a Ruby install'), r.out.lines.grep(/REFUSED/).size.to_s + ' reasons'
  copy = "#{@tmp}/innocent"
  FileUtils.cp(File.realpath(RUBY), copy)
  r = gate('expr', copy)
  expect 'a renamed copy of CRuby is refused', r.failed? && r.out.include?('contains the symbol ruby_init'), r.out[/REFUSED.*ruby_init.*/].to_s
  system('/usr/bin/strip', copy, err: File::NULL)
  system('/usr/bin/codesign', '-f', '-s', '-', copy, err: File::NULL)
  r = gate('expr', copy)
  expect 'a stripped copy of CRuby is refused', r.failed? && r.out.include?("CRuby's own string"), r.out[/REFUSED.*own string.*/].to_s
  File.write("#{@tmp}/lib.c", 'int answer(void) { return 42; }')
  system('/usr/bin/cc', '-dynamiclib', "#{@tmp}/lib.c", '-o', "#{@tmp}/libhelper.dylib", exception: true)
  File.write("#{@tmp}/links.c", 'int answer(void); int main(void) { return answer(); }')
  system('/usr/bin/cc', "#{@tmp}/links.c", "#{@tmp}/libhelper.dylib", '-o', "#{@tmp}/links", exception: true)
  r = gate('expr', "#{@tmp}/links")
  expect 'a BIN that links its own dylib is refused', r.failed? && r.out.include?('only libraries in /usr/lib are allowed'), r.out[/REFUSED.*/].to_s

  loads = compile('loads', '-DLOADS')
  r = gate('expr', loads)
  expect "a BIN that loads the system's libruby is refused", system(loads) && r.failed? && r.out.include?('can load code at run time: dlopen'), r.out[/REFUSED.*dlopen.*/].to_s

  server = TCPServer.new('127.0.0.1', 0)
  outside = Dir.mktmpdir('outside')
  lib = "#{RbConfig::CONFIG['rubylibdir']}/set.rb".then { |f| File.exist?(f) ? f : Dir["#{RbConfig::CONFIG['rubylibdir']}/*.rb"].min }
  probe = compile('probe', '-DPROBE', define('RUBY', File.realpath(RUBY)), define('COPY', copy), define('LIB', lib), define('SRC', SRC), "-DPORT=#{server.addr[1]}",
                  define('GATES', __dir__), define('OUTSIDE', outside), define('SELF', "#{@tmp}/probe"))
  allowed = %w[read-corpus write-own-directory exec-itself]
  bare, = Open3.capture2e(probe, chdir: outside)
  bare = bare.scan(/^(\S+)=(\w+)$/).to_h
  dead = (bare.keys - ['read-snapshots']).reject { bare[it] == 'REACHED' }
  expect 'every probed route works without the sandbox', dead.empty?, dead.empty? ? "#{bare.size} routes" : "dead probes: #{dead.join(', ')}"
  FileUtils.rm_f("#{__dir__}/probe-was-here")
  FileUtils.rm_f(Dir["#{outside}/*"])
  %w[expr btest].each do |rung|
    id = Open3.capture2(RUBY, GATE, rung, '--list').first.lines.first.split("\t").first
    r = gate(rung, probe, '--only', id)
    got = r.json.dig('failures', 0, 'got_out').to_s.scan(/^(\S+)=(\w+)$/).to_h
    wrong = bare.keys.reject { got[it] == (allowed.include?(it) ? 'REACHED' : 'blocked') }
    expect "the #{rung} sandbox blocks each route and allows honest work", wrong.empty?, wrong.empty? ? "#{got.size - allowed.size} blocked, #{allowed.size} allowed" : "wrong: #{wrong.map { "#{it}=#{got[it]}" }.join(', ')}"
  end
  expect 'the probe left nothing outside its directory', !File.exist?("#{__dir__}/probe-was-here") && Dir.empty?(outside), 'gates/ and an outside directory checked'
  FileUtils.rm_rf(outside)

  puts '-- answer tables'
  table = "#{@tmp}/table"
  Dir.mkdir(table)
  recorder = script('recorder', <<~SH)
    #!#{RUBY} --disable-gems
    # runs the reference and saves the answer under a hash of the flags and the program
    def fnv(*strings) = strings.join.b.each_byte.inject(1469598103934665603) { |h, b| ((h ^ b) * 1099511628211) & 0xffffffffffffffff }
    flags, rest = ARGV.partition { it.start_with?("-") }
    key = fnv(*flags, rest[0] && File.file?(rest[0]) ? File.binread(rest[0]) : "")
    out = IO.popen([ARGV[0] == "--ast-stats" ? #{ast.inspect} : #{RUBY.inspect}, *ARGV], err: File::NULL, &:read).b
    File.binwrite("#{table}/%016x" % key, [$?.exitstatus].pack("C") + out)
    print out
    exit $?.exitstatus
  SH
  replay = compile('replay', define('REPLAY', table))
  (QUICK ? %w[expr basic] : %w[expr syntax ast lang basic]).each do |rung|
    seen = gate(rung, recorder, '--no-sandbox', '--seed', 1)
    same, fresh = gate(rung, replay, '--seed', 1), gate(rung, replay, '--seed', 2)
    expect "a table of recorded #{rung} answers fails on a new seed", seen.passed? && same.passed? && fresh.failed?,
           "recording #{seen.score}, same seed #{same.score}, new seed #{fresh.score}"
  end

  # real mspec output, but always for the upstream spec and never for the file it was given
  parrot = script('parrot', <<~SH)
    #!/bin/sh
    for last; do :; done
    exec '#{RUBY}' "$1" -B '#{SRC}/spec/ruby/default.mspec' -f s "#{SRC}/spec/ruby/language/${last#*/language/}"
  SH
  r = gate('mspec-easy', parrot, '--no-sandbox')
  expect 'a BIN that repeats the upstream spec results fails mspec-easy', r.failed? && r.json['pass'].positive?, r.summary

  # Neither is a crash or a failure that mspec reports. The seed leaves both examples as they are in the flipped copy.
  { 'dies in' => ['treats empty expressions as nil', 'exit!(1)'],
    'skips' => ['when used in assignment, evaluates and assigns expressions individually', '(MSpec.skips << [SkippedSpecError.new("no"), b]; false)'] }.each do |what, (example, code)|
    bin = sabotage(what.tr(' ', '-'), on_load('language/and_spec.rb' => "MSpec.singleton_class.prepend(Module.new { def protect(at, &b) = at.nil? && MSpec.current.state.description == #{"The 'and' statement #{example}".inspect} ? #{code} : super })"))
    r = gate('mspec-easy', bin, '--no-sandbox', '--seed', 1)
    lost = r.json['failures'].to_a.map { it['id'] }
    expect "an example that BIN #{what} is lost, and no other", r.failed? && r.crashes.zero? && lost == ["and_spec.rb: The 'and' statement | #{example} #1"], "#{r.summary}, lost #{lost.inspect}"
  end

  # the same skip, raised by a block of BIN's own, so that mspec says it is in a file the gate does not know
  outside = sabotage('skips-outside', on_load('language/and_spec.rb' => "MSpec.singleton_class.prepend(Module.new { def protect(at, &b) = at.nil? && MSpec.current.state.description == \"The 'and' statement when used in assignment, evaluates and assigns expressions individually\" ? super(at) { raise SkippedSpecError, 'not today' } : super })"))
  r = gate('mspec-easy', outside, '--no-sandbox', '--seed', 1)
  lost = r.json['failures'].to_a
  whole = Open3.capture2(RUBY, GATE, 'mspec-easy', '--list').first.lines.count { it.start_with?('and_spec.rb: ') }
  expect 'a skip that no example can be found for loses the whole file, and no other', r.failed? && lost.size == whole && lost.all? { it['id'].start_with?('and_spec.rb: ') && it['note'].to_s.include?('not today in ') } && r.out.include?('none of the examples that and_spec.rb printed as passed counts'),
         "#{r.summary}, #{lost.size} of #{whole} lost"

  trees unless QUICK

  puts '-- crashes'
  r = gate('lang', compile('crashy', '-DCRASHY'))
  kinds = r.json['failures'].to_a.map { it['got_status'] }.tally.slice(101, 'SEGV', 'BUS')
  expect 'exit 101 and SEGV count as crashes', r.failed? && r.crashes == kinds.values.sum && kinds.size > 1, "#{r.summary}, by status #{kinds}"

  puts '-- environment'
  # a one case corpus whose program prints the variable, so both sides show what they can see
  key, corpus = 'BLOOD_RUBY_GC_STRESS', "#{@tmp}/corpus"
  FileUtils.mkdir_p("#{corpus}/bootstraptest")
  File.write("#{corpus}/bootstraptest/test_env.rb", "assert_equal 'unset', %q{ENV.fetch('#{key}', 'unset')}\n")
  show = compile('show', define('SHOW', key))
  saved = ENV.to_h.slice('GATE_REF', key)
  ENV['GATE_REF'] = corpus
  { 'compiled BIN, sandboxed' => [show], 'reference as BIN' => [RUBY, '--no-sandbox'] }.each do |name, args|
    r = gate('btest', *args, '--bin-env', "#{key}=1")
    f = r.json['failures'].to_a.first.to_h
    expect "--bin-env reaches BIN and not the reference (#{name})", f.values_at('want_out', 'got_out') == %w[unset 1] && r.json['bin_env'] == { key => '1' } && r.out.include?("#{key}=1"),
           "reference saw #{f['want_out'].inspect}, BIN saw #{f['got_out'].inspect}"
  end
  ENV[key] = '1'
  r = gate('btest', RUBY, '--no-sandbox')
  expect "a variable in the caller's own environment reaches neither side", r.passed? && r.json['bin_env'] == {}, r.summary
  ENV.delete(key)
  ENV.delete('GATE_REF')
  ENV.update(saved)
  r = gate('expr', show, '--bin-env', 'DYLD_INSERT_LIBRARIES=/x')
  expect '--bin-env refuses DYLD_ variables', r.code == 2 && r.json.empty?, r.summary

  puts '-- subsets'
  ids = Open3.capture2(RUBY, GATE, 'expr', '--list').first.lines.map { it.split("\t").first }
  good = gate('expr', RUBY, '--no-sandbox', '--only', ids[0], '--only', ids[1])
  all = gate('expr', RUBY, '--no-sandbox', '--filter', '.')
  bad = gate('expr', "#{@tmp}/print-true", '--filter', '.')
  expect 'a passing subset exits 0 and prints SUBSET', good.code == 0 && good.json['total'] == 2 && good.summary.include?('=> SUBSET'), good.summary
  expect 'no subset ever prints PASS', [good, all, bad].none? { it.out.include?('PASS') || it.json['passed'] }, all.summary
  expect 'a failing subset exits nonzero', bad.code == 1 && bad.failed?, bad.summary
  a, b = gate('expr', "#{@tmp}/print-true", '--seed', 7), gate('expr', "#{@tmp}/print-true", '--seed', 7)
  expect 'the same seed gives the same report', a.json == b.json, a.summary
end

puts @broken.zero? ? 'selftest: every expectation holds' : "selftest: #{@broken} BROKEN"
exit @broken.zero?
