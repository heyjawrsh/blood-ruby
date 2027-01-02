# Rungs mspec-core and mspec-lib: spec/ruby/core and part of spec/ruby/library, run the way mspec-lang runs
# language/. They touch files, processes and the clock, so a few things differ:
# - The reference runs in the same sandbox as BIN, and BIN has to do what it did there: pass, fail or skip.
# - One `.should ==` in three is flipped, not one in seven, and in the shared files too. Most of these examples use
#   another matcher: with one in seven, a BIN that never looks at the flipped copy gets up to 90%. This way it gets 75%.
# - A file is limited by processor time, so that a busy machine does not look like a hang.
class MspecTreeRung < MspecRung
  LIBRARIES = [
    'English',  # $ERROR_INFO and the other long names of special variables
    'io-wait',  # IO#wait and friends, core in 4.1
    'monitor',  # Monitor and MonitorMixin
    'pathname', # Pathname, most of it core in 4.1 but its specs are still here
    'pp',       # Kernel#pp and PP.pp
    'rbconfig', # RbConfig and RbConfig::SIZEOF
    'stringio', # StringIO
    'tempfile', # Tempfile
    'thread',   # the old file name of Thread::Queue, core today
    'timeout',  # Timeout.timeout
    'tmpdir',   # Dir.mktmpdir and Dir.tmpdir
    'weakref'   # WeakRef
  ].freeze
  FLIP = 3     # one `.should ==` in this many
  CPU = 20     # seconds of processor time for one file, the reference needs 2 at most
  CLOCK = 30.0 # seconds on the clock, for a file that waits instead of working. The reference needs 3 on a busy machine

  def corpus = @g.opt.rung == 'mspec-core' ? 'core' : 'library'
  def counts?(_result) = true

  def files
    dirs = corpus == 'core' ? Dir.children(base).select { File.directory?("#{base}/#{it}") }.sort : LIBRARIES
    unknown = @g.opt.dirs - dirs
    unless unknown.empty?
      warn "no such directory in #{@g.opt.rung}: #{unknown.join(', ')} (there are #{dirs.join(' ')})"
      exit 2
    end
    dirs &= @g.opt.dirs unless @g.opt.dirs.empty?
    dirs.flat_map { |d| Dir["#{base}/#{d}/**/*_spec.rb"] }.map { it.delete_prefix("#{base}/") }.sort
  end

  def cases
    @g.sandbox_reference!
    timed('reference') { super }.tap do
      late = @want.select { |_, w| w[:real].ran.status == 'timeout' }.keys
      unless late.empty?
        warn "the reference ran out of time in #{late.join(', ')}, so what to expect is not known: try again when the machine is less busy"
        exit 2
      end
      none = @want.select { |_, w| w[:real].examples.empty? }.keys
      notes << "#{none.size} files without an example on the reference, not counted: #{none.join(' ')}" unless none.empty?
    end
  end

  def run(cases)
    @all = cases
    timed('BIN') { super }.tap do
      dead = @got.flat_map { |f, g| g.values.zip(@want[f].values).filter_map { |r, w| "#{f} (#{r.ran.status})" if Runner.crash?(r.ran, w.ran) } }.uniq
      notes << "crashed: #{dead.join(', ')}" unless dead.empty?
    end
  end

  # One row per top-level directory, the most failures first.
  def table(results)
    bad = results.reject(&:ok).map(&:id).to_set
    rows = @all.group_by { it[:file][%r{\A[^/]+}] }.map do |dir, cs|
      files = cs.group_by { it[:file] }
      runs = files.keys.flat_map { |f| %i[real canary].map { |k| [@got[f][k].ran, @want[f][k].ran] } }
      passed = cs.count { !bad.include?(it[:id]) }
      states = cs.map { @want[it[:file]][:real].examples[it[:key]] }.tally
      { dir:, files: files.size, examples: cs.size, passed:, percent: (100.0 * passed / cs.size).floor(1), unloaded: files.count { |f, _| unloaded?(f) }, unrun: cs.count { unrun?(it) },
        crashes: runs.count { Runner.crash?(_1, _2) }, timeouts: runs.count { |g, w| g.status == 'timeout' && w.status != 'timeout' },
        ref_failed: states.fetch(:fail, 0), ref_skipped: states.fetch(:skip, 0) }
    end
    rows.sort_by { [it[:passed] - it[:examples], it[:dir]] }
  end

  # Files with examples that BIN did not get to the end of, the most first. `why` is what stopped it, as far as it can be told.
  def unfinished
    @all.group_by { it[:file] }.filter_map { |f, cs| { file: f, examples: cs.size, unrun: cs.count { unrun?(it) }, loaded: !unloaded?(f), why: why(f) } if cs.any? { unrun?(it) } }
        .sort_by { [-it[:unrun], it[:file]] }
  end

  def notes = @notes ||= []

  private

  def unloaded?(file) = @got[file][:real].examples.empty?
  def unrun?(c) = [nil, :unfinished].include?(@got[c[:file]][:real].examples[c[:key]])

  def why(file)
    examples, ran = @got[file][:real].then { [it.examples, it.ran] }
    last = examples.empty? ? 'before the first example' : "#{examples.values.last == :unfinished ? 'in' : 'after'}: #{name(examples.keys.last)}"
    return "#{ran.status == 'timeout' ? 'hangs' : "dies (#{ran.status})"} #{last}" unless [0, 1].include?(ran.status)
    out, err = [ran.out, ran.err].map { it.dup.force_encoding('UTF-8').scrub.gsub(%r{#{Regexp.escape(@g.root)}/in/[^/]+/}, '') }
    said = out[/^An exception occurred during: (?!Mock|before :each|after ).*\n(.+)/, 1] || (err.lines.grep(/Error/).first if examples.empty?)
    said ? said.strip : 'no error, so a guard skips them or their names differ'
  end

  def flip(root)
    Dir["#{root}/{#{corpus}/**/{*_spec,shared/**/*},shared/**/*}.rb"].uniq.each do |f|
      rng = Variant.rng(@g.opt.seed, f.delete_prefix(root))
      File.binwrite(f, File.binread(f).gsub(/\.should ==/n) { rng.rand(FLIP).zero? ? '.should_not ==' : it })
    end
  end

  # Reads the output once the reference has shown which contexts a file has.
  def both(who, files)
    super.each { |f, runs| runs.each { |k, r| runs[k] = read(r.ran, @roots[k], f) } }.tap { @got = it if who == :bin }
  end

  def one(who, root, file)
    exe = who == :bin ? @g.opt.bin : REF_RUBY
    ran = @g.side(who, ["#{SRC}/spec/mspec/bin/mspec-run", '--print-skips', '-B', "#{root}/default.mspec", '-f', 's', "#{root}/#{corpus}/#{file}"],
                  timeout: CLOCK, cpu: CPU) do |dir|
      @owners[dir] = file
      # some specs look their user up, and some split RUBY_FLAGS, which the mspec command would have set
      { 'RUBY_EXE' => exe, 'RUBY_FLAGS' => '', 'SPEC_TEMP_DIR' => "#{dir}/t", 'USER' => Etc.getpwuid.name }
    end
    Report.new(nil, nil, ran)
  end

  def read(ran, root, file)
    @contexts = (@known ||= {})[file]
    @fresh = []
    examples, names = parse(ran.out)
    @known[file] ||= @fresh
    # the name is printed before the example runs, so without a line end it hung or died in there
    last = examples.keys.last
    examples[last] = :unfinished if examples[last] == :pass && ran.out.b.match?(/^- [^\n]*\z/n)
    skip(examples, ran.out, root, file)
    Report.new(examples, details(ran.out, names), ran)
  end

  # mspec reports a skipped example like one that passed, and names it in a list at the end
  def skip(examples, out, root, file)
    list = out.dup.force_encoding('UTF-8').scrub[/^Skips:\n(.*?)\n\n/m, 1] or return
    names = list.lines(chomp: true).filter_map { |l| l =~ / in #{Regexp.escape(root)}\/(.+):(\d+)\z/ && its($1)[$2.to_i] }
    examples.each { |k, v| examples[k] = :skip if v == :pass && names.any? { it.include?(%("#{name(k)}")) || it.include?("'#{name(k)}'") } }
  end

  # mspec puts an empty line before the name of a context, which tells the first run, that of the reference, what the
  # contexts are. Any other line was printed by a spec or a child of it, and must not rename the examples that follow.
  def context?(line, before)
    return @contexts.include?(line) if @contexts
    before.empty? && @fresh << line
  end

  def name(key) = key.split(' | ', 2).last.sub(/ #\d+\z/, '')

  # the `it` lines of a file under spec/ruby, by line number
  def its(path)
    (@its ||= {})[path] ||= File.binread("#{SRC}/spec/ruby/#{path}").force_encoding('UTF-8').scrub.lines
                                .each_with_index.filter_map { |l, i| [i + 1, l] if l.match?(/^\s*it\b/) }.to_h
  rescue Errno::ENOENT
    {}
  end

  # in the file itself, then the shared files of its directory, then those of the others
  def locate(file, key)
    @shared ||= Dir["#{base}/**/shared/**/*.rb", "#{SRC}/spec/ruby/shared/**/*.rb"].map { it.delete_prefix("#{SRC}/spec/ruby/") }.sort
    @near ||= Hash.new { |h, dir| h[dir] = @shared.partition { |f| f.start_with?("#{corpus}/#{dir}/") }.flatten }
    ["#{corpus}/#{file}", *@near[file[%r{\A[^/]+}]]].each do |f|
      line, = its(f).find { |_, l| l.include?(name(key)) }
      return "spec/ruby/#{f}:#{line}" if line
    end
    "spec/ruby/#{corpus}/#{file}:1"
  end

  # Wall and processor time of a phase. What outlived its file is stopped at the end of it.
  def timed(who)
    @owners = {}
    wall, cpu = Runner.now, Process.times.then { it.cutime + it.cstime }
    yield
  ensure
    strays = @g.sweep.filter_map { |dir| @owners[dir] }.uniq
    notes << format('%-10s %d s, %d s of processor time', "#{who}:", Runner.now - wall, Process.times.then { it.cutime + it.cstime } - cpu)
    notes << "           left processes behind, now stopped: #{strays.join(', ')}" unless strays.empty?
  end
end
