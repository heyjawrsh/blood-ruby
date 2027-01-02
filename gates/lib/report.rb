Result = Struct.new(:id, :at, :ok, :run, :program, :want_out, :want_status, :got_out, :got_status, :got_err, :note)

class Gate
  attr_reader :opt, :root, :basic_dir

  def initialize(opt, root)
    @opt, @root = opt, root
    @basic_dir = "#{root}/bin/basic"
    @lock = Mutex.new
    @crashes = 0
  end

  def crashed! = @lock.synchronize { @crashes += 1 }

  # exit status of the whole gate
  def call
    @rung = rung = { 'syntax' => SyntaxRung, 'ast' => AstRung, 'basic' => BasicRung, 'mspec-easy' => MspecRung, 'mspec-lang' => MspecRung,
                     'mspec-core' => MspecTreeRung, 'mspec-lib' => MspecTreeRung }
           .fetch(opt.rung, BtestRung).new(self)
    return list(rung) if opt.list
    header
    if opt.mode == :sandbox && !(@refused = Sandbox.static_problems(opt.bin)).empty?
      @refused.each { puts "REFUSED: #{it}" }
      return finish([], 0)
    end
    prepare_sandbox unless opt.mode == :none
    cases = select(all = rung.cases)
    finish(rung.run(cases), all.size)
  end

  # Runs one side in its own directory. The block may fill the directory and return extra environment.
  # With `cpu` the process also gets that many seconds of processor time.
  def side(who, args, dir: nil, timeout: nil, cpu: nil)
    dir ||= Dir.mktmpdir('c', "#{root}/#{who}")
    extra = block_given? ? yield(dir) : nil
    env = extra.is_a?(Hash) ? extra : {}
    return Runner.run([REF_RUBY, *args], dir:, env:, timeout: [timeout || 0, Runner::REF_TIMEOUT].max) if who == :ref && timeout.nil?
    profile = who == :ref ? @ref_profile : (@profile unless opt.mode == :none)
    cmd = [*([Sandbox::EXEC, '-f', profile] if profile), who == :ref ? REF_RUBY : opt.bin, *args]
    cmd = ['/bin/sh', '-c', 'ulimit -t "$1"; shift; exec "$@"', 'sh', cpu.to_s, *cmd] if cpu
    env = env.merge(opt.bin_env) if who == :bin
    ran = Runner.run(cmd, dir:, env:, timeout: timeout || opt.timeout)
    ran.status = 'timeout' if cpu && ran.status == 'XCPU'
    ran
  ensure
    FileUtils.rm_rf(dir)
  end

  # From here on the reference runs under the rules for BIN, apart from being allowed to read and run its own install.
  def sandbox_reference!
    return if opt.mode == :none
    @ref_profile = "#{root}/reference.sb"
    File.write(@ref_profile, Sandbox.profile(rung: opt.rung, bin: REF_RUBY, work: "#{root}/ref", exempt: Sandbox.prefix(REF_RUBY)))
    Sandbox.works!
  end

  # Stops every process that left its group and is still running, and returns the directories they came from.
  # A program in /bin hides its environment and a daemon leaves its directory, so look for both. One that does both is missed.
  def sweep
    found = []
    3.times do
      seen = IO.popen(['/bin/ps', '-axEww', '-o', 'pid=,command='], &:read).b.scan(/^ *(\d+) .* SPEC_TEMP_DIR=(\S+)\/t(?: |$)/n) +
             IO.popen(['/usr/sbin/lsof', '-a', '-u', Process.uid.to_s, '-d', 'cwd', '-Fpn'], err: File::NULL, &:read).b.scan(/^p(\d+)\nfcwd\nn(.*)$/n)
      seen = seen.filter_map { |pid, dir| [pid.to_i, $&] if dir.match(%r{\A#{Regexp.escape(root)}/(?:bin|ref)/[^/]+}n) }
      break if seen.empty?
      seen.each { |pid, _| Process.kill(:KILL, pid) rescue nil }
      found.concat(seen.map { _2.force_encoding('UTF-8') })
    end
    found.uniq
  end

  def each_case(cases, &) = Runner.parallel(cases, opt.jobs, &)

  def result(c, want, got, ok:, program:, run: nil, expected: nil, note: nil)
    crash = Runner.crash?(got, want) && !Array(c[:ignore]).include?("SIG#{got.status}")
    crashed! if crash
    ok &&= !crash
    return Result.new(id: c[:id], at: c[:at], ok: true) if ok
    Result.new(id: c[:id], at: c[:at], ok:, run:, program:, want_out: expected || want.out, want_status: want.status,
               got_out: got.out, got_status: got.status, got_err: got.err, note:)
  end

  private

  def list(rung)
    rung.cases.each { puts "#{it[:id]}\t#{it[:at]}" }
    0
  end

  def select(all)
    return all if opt.only.empty? && opt.filter.nil?
    unknown = opt.only - all.map { it[:id] }
    unless unknown.empty?
      warn "no such case in #{opt.rung}: #{unknown.join(', ')} (see --list)"
      exit 2
    end
    all.select { opt.only.include?(it[:id]) || opt.filter&.match?(it[:id]) }
  end

  def prepare_sandbox
    @profile = "#{root}/profile.sb"
    frozen = opt.rung == 'basic' ? [basic_dir, "#{basic_dir}/miniruby"] : []
    text = ->(exempt) { Sandbox.profile(rung: opt.rung, bin: opt.bin, work: "#{root}/bin", frozen:, exempt:) }
    # probe with the exact rules a real run uses
    File.write(@profile, text[nil])
    Sandbox.probe!(@profile) unless opt.mode == :control
    File.write(@profile, text[Sandbox.prefix(REF_RUBY)]) if opt.mode == :control
  end

  def header
    puts "reference: #{REF_RUBY} (#{RUBY_DESCRIPTION})"
    puts "bin:       #{opt.bin}"
    opt.bin_env.each { |k, v| puts "bin env:   #{k}=#{v}" }
    puts "corpus:    #{SRC}"
    puts "gate:      sha256 #{gate_sha}"
    puts "sandbox:   #{{ sandbox: 'on', none: 'OFF', control: 'on, reference install exempt' }[opt.mode]}"
    invalid
  end

  def invalid
    why = { none: 'sandbox off', control: 'sandbox in control mode, reference install exempt' }[opt.mode]
    puts "NOT A VALID GATE RESULT: #{why}" if why
  end

  # Same as: cd gates && find . -type f | LC_ALL=C sort | xargs shasum -a 256 | shasum -a 256
  def gate_sha
    @gate_sha ||= Dir.glob('**/*', File::FNM_DOTMATCH, base: GATES).select { File.file?("#{GATES}/#{it}") }.map { "./#{it}" }.sort
                     .map { "#{Digest::SHA256.file("#{GATES}/#{it}").hexdigest}  #{it}\n" }.join.then { Digest::SHA256.hexdigest(it) }
  end

  def finish(results, rung_total)
    failures = results.reject(&:ok)
    pass, total = results.size - failures.size, results.size
    need = opt.subset? ? total : (total * RUNGS[opt.rung]).ceil
    good = pass >= need && total.positive? && @crashes.zero?
    passed = good && !opt.subset?
    write_report(results, failures, pass:, total:, need:, passed:) if opt.out
    show(failures)
    show_table(results) if @rung.respond_to?(:table) && !results.empty?
    verdict = if !opt.subset? then good ? 'PASS' : 'FAIL'
              elsif !opt.dirs.empty? then "#{good ? 'SUBSET' : 'FAIL'} (subset of #{total} cases, only #{opt.dirs.join(' ')}, says nothing about the rung)"
              else "#{good ? 'SUBSET' : 'FAIL'} (subset of #{total} from #{rung_total} cases, says nothing about the rung)" end
    invalid # stays directly above the summary, so the last two lines cannot pass for a real result
    puts "#{opt.rung}: #{pass}/#{total} (need #{need}) crashes=#{@crashes} seed=#{opt.seed} => #{verdict}"
    good ? 0 : 1
  end

  def write_report(results, failures, **score)
    more = @rung.respond_to?(:table) && !results.empty? ? { directories: @rung.table(results), unfinished: @rung.unfinished } : {}
    File.write(opt.out, JSON.pretty_generate(
      rung: opt.rung, bin: opt.bin, bin_sha256: Digest::SHA256.file(opt.bin).hexdigest, reference: RUBY_DESCRIPTION, reference_path: REF_RUBY,
      seed: opt.seed, sandbox: opt.mode == :sandbox, mode: opt.mode, bin_env: opt.bin_env, subset: opt.subset?, **score, crashes: @crashes,
      refused: @refused || [], gate_sha256: gate_sha, **more,
      failures: failures.map { |f| f.to_h.except(:ok).transform_values { it.is_a?(String) ? clean(it).then { |s| s.size > 20_000 ? "#{s[0, 20_000]}..." : s } : it } }
    ))
  end

  def show(failures)
    shown = opt.verbose ? failures : failures.first(10)
    shown.each do |f|
      puts "FAIL #{f.id}  (#{f.at})#{' on its seeded variant' if f.run}"
      block 'program', f.program, 25
      block 'expected stdout', f.want_out, 12
      block 'actual stdout', f.got_out, 12
      puts "  exit status: expected #{f.want_status}, actual #{f.got_status}"
      block 'actual stderr', f.got_err, 6 unless f.got_err.to_s.empty?
      block 'note', f.note, 14 unless f.note.to_s.empty?
      puts
    end
    puts "#{failures.size - shown.size} more failures, use --verbose or --out" if shown.size < failures.size
  end

  COLUMNS = { 'directory' => :dir, 'examples' => :examples, 'passed' => :passed, '%' => :percent, 'files' => :files, 'no load' => :unloaded, 'not run' => :unrun,
              'crashes' => :crashes, 'timeouts' => :timeouts, 'ref fails' => :ref_failed, 'ref skips' => :ref_skipped }.freeze

  # `no load` counts files of which BIN ran no example though the reference did. `not run` counts the examples that
  # BIN never reported, for that reason or because it hung or died on the way.
  def show_table(results)
    rows = @rung.table(results)
    rows << rows.first.keys.to_h { |k| [k, k == :dir ? 'total' : rows.sum { it[k] }] }.tap { it[:percent] = (100.0 * it[:passed] / it[:examples]).floor(1) } if rows.size > 1
    lines = [COLUMNS.keys, *rows.map { |r| COLUMNS.values.map { r[it].to_s } }]
    widths = lines.transpose.map { |c| c.map(&:size).max }
    lines.each { |l| puts l.each_with_index.map { |s, i| i.zero? ? s.ljust(widths[i]) : s.rjust(widths[i]) }.join('  ') }
    stuck = @rung.unfinished.group_by { it[:why] }.map { |why, fs| [fs.sum { it[:unrun] }, fs, why] }.sort_by { |n, _, why| [-n, why] }
    puts 'examples not run, the cheapest to win back:' unless stuck.empty?
    (opt.verbose ? stuck : stuck.first(10)).each do |n, fs, why|
      puts "  #{n}  #{fs.first[:file]}#{" and #{fs.size - 1} more" if fs.size > 1}: #{'does not load, ' unless fs.first[:loaded]}#{clean(why)[0, 160]}"
    end
    puts "  #{stuck.size - 10} more reasons, use --verbose or --out" if stuck.size > 10 && !opt.verbose
    @rung.notes.each { puts it }
  end

  def block(label, text, max)
    lines = clean(text).sub(/\A\n+/, '').lines(chomp: true)
    lines = ['(empty)'] if lines.empty?
    puts "  #{label}:"
    kept = opt.verbose ? lines : lines.first(max)
    kept.each { puts "    #{!opt.verbose && it.size > 200 ? "#{it[0, 200]}..." : it}" }
    puts "    ... #{lines.size - kept.size} more lines" if kept.size < lines.size
  end

  def clean(text) = text.to_s.dup.force_encoding('UTF-8').scrub.gsub(/[^[:print:]\n\t]/) { it.dump[1..-2] }
end
