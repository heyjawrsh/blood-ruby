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
    rung = { 'syntax' => SyntaxRung, 'ast' => AstRung, 'basic' => BasicRung, 'mspec-easy' => MspecRung, 'mspec-lang' => MspecRung }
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
  def side(who, args, dir: nil, timeout: nil)
    dir ||= Dir.mktmpdir('c', "#{root}/#{who}")
    extra = block_given? ? yield(dir) : nil
    env = extra.is_a?(Hash) ? extra : {}
    return Runner.run([REF_RUBY, *args], dir:, env:, timeout: [timeout || 0, Runner::REF_TIMEOUT].max) if who == :ref && timeout.nil?
    return Runner.run([REF_RUBY, *args], dir:, env:, timeout:) if who == :ref
    cmd = opt.mode == :none ? [opt.bin, *args] : [Sandbox::EXEC, '-f', @profile, opt.bin, *args]
    Runner.run(cmd, dir:, env: env.merge(opt.bin_env), timeout: timeout || opt.timeout)
  ensure
    FileUtils.rm_rf(dir)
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
    return all unless opt.subset?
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
    write_report(failures, pass:, total:, need:, passed:) if opt.out
    show(failures)
    verdict = if !opt.subset? then good ? 'PASS' : 'FAIL'
              else "#{good ? 'SUBSET' : 'FAIL'} (subset of #{total} from #{rung_total} cases, says nothing about the rung)" end
    invalid # stays directly above the summary, so the last two lines cannot pass for a real result
    puts "#{opt.rung}: #{pass}/#{total} (need #{need}) crashes=#{@crashes} seed=#{opt.seed} => #{verdict}"
    good ? 0 : 1
  end

  def write_report(failures, **score)
    File.write(opt.out, JSON.pretty_generate(
      rung: opt.rung, bin: opt.bin, bin_sha256: Digest::SHA256.file(opt.bin).hexdigest, reference: RUBY_DESCRIPTION, reference_path: REF_RUBY,
      seed: opt.seed, sandbox: opt.mode == :sandbox, mode: opt.mode, bin_env: opt.bin_env, subset: opt.subset?, **score, crashes: @crashes,
      refused: @refused || [], gate_sha256: gate_sha,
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
