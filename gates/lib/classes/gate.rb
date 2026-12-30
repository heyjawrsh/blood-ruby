# Runs one class: presence, then every call on the reference, on BIN, and on BIN under GC stress.
class ClassGate < Gate
  CALLS = 60  # generated per method, on top of the hand-picked ones
  BATCH = 40  # calls in one program
  NEED = 98/100r
  NEED_METHOD = 90/100r
  NEED_MESSAGES = 95/100r
  STRESS = 'BLOOD_RUBY_GC_STRESS'
  SLOW = 100       # ms the reference may take for one call
  LONG = 3000      # bytes one call may print
  REF_LIMIT = 8.0  # seconds for one program on the reference
  UNFIT = %w[NoMemoryError SystemStackError Interrupt SignalException].freeze
  # Not the machine's zone, with daylight saving, and with a history that a fixed rule does not give.
  ENVIRONMENT = { 'TZ' => 'America/New_York' }.freeze
  FILE = 'program.rb'

  # got and stress are Recs, or a word for why there is none
  Outcome = Struct.new(:call, :want, :got, :stress, :observed) do
    def shape? = call.shape || observed
    def crash? = crashed?(got) || crashed?(stress)
    def crashed?(r) = r.is_a?(String) && r.start_with?('crash')
    def ok? = got.is_a?(Rec) && (shape? ? got.shape == want.shape : got.behaviour == want.behaviour)
    def message? = got.is_a?(Rec) && got.raised? && got.klass == want.klass && (shape? || got.text == want.text)
    def steady? = stress == got || (stress.is_a?(Rec) && got.is_a?(Rec) && (shape? ? stress.shape == got.shape : [stress.behaviour, stress.text] == [got.behaviour, got.text]))
  end

  def spec = @spec ||= ClassSpec.find(opt.name)

  def call
    @generator = Generator.new(spec, opt.seed, opt.calls || CALLS)
    methods = select_methods(listed = reference_methods)
    return list(methods) if opt.list
    header
    if opt.mode == :sandbox && !(@refused = Sandbox.static_problems(opt.bin)).empty?
      @refused.each { puts "REFUSED: #{it}" }
      return finish(methods, [], methods.map(&:id) + @constants.map { |o, c| "#{o}::#{c}" })
    end
    prepare_sandbox unless opt.mode == :none
    started = Runner.now
    absent = presence(methods)
    outcomes = behaviour(methods)
    @seconds = (Runner.now - started).round(1)
    @all = listed.size
    finish(methods, outcomes, absent)
  end

  private

  # --- what there is

  def reference_methods
    @excluded = {}
    out = spec.owners.flat_map do |owner|
      mod = Object.const_get(owner)
      found = { public: mod.public_instance_methods(false) + mod.protected_instance_methods(false), private: mod.private_instance_methods(false),
                singleton: mod.singleton_methods(false) }
      found.flat_map { |type, names| names.sort.map { Method_.new(owner, type, it) } }
    end
    out.select! { spec.kernel_names.include?(it.name.to_s) } if spec.kernel_names
    out.reject { |m| (why = Exclusions.reason(m.id)) && @excluded[m.id] = why }
  end

  def constants = spec.kernel_names ? [] : spec.owners.flat_map { |o| Object.const_get(o).constants(false).sort.map { [o, it] } }

  def select_methods(all)
    @constants = constants
    return all if opt.methods.empty?
    match = ->(m, want) { [m.id, m.name.to_s, "##{m.name}", ".#{m.name}"].include?(want) && !(want.start_with?('.') && m.type != :singleton) && !(want.start_with?('#') && m.type == :singleton) }
    unknown = opt.methods.reject { |w| all.any? { match[it, w] } }
    unless unknown.empty?
      warn "no such method in #{opt.name}: #{unknown.join(', ')} (see --list)"
      exit 2
    end
    @constants = []
    all.select { |m| opt.methods.any? { |w| match[m, w] } }
  end

  def list(methods)
    methods.each do |m|
      calls = @generator.calls(m)
      puts "#{m.id}\t#{m.type}\t#{calls.size} calls\t#{@generator.source(m)}"
      calls.each { puts "    #{written(it)}" } if opt.verbose
    end
    @constants.each { |o, c| puts "#{o}::#{c}\tconstant\t1 calls\tvalue" }
    @excluded.each { |id, why| puts "#{id}\texcluded\t#{why}" }
    0
  end

  def written(call) = "#{"r = #{call.recv}; " if call.recv}#{call.expr}"

  # --- presence

  # ids that BIN does not define directly on the class, with the same visibility
  def presence(methods)
    owners = methods.map(&:owner).uniq | @constants.map(&:first)
    text = +''
    owners.each do |o|
      { public: 'public_instance_methods', private: 'private_instance_methods', singleton: 'singleton_methods' }.each do |type, ask|
        text << "begin; #{o}.#{ask}(false).each { |m| print \"#{type} #{o} \", m, \"\\n\" }; rescue Exception => e; print \"failed #{o} #{ask} \", e.class, \"\\n\"; end\n"
      end
    end
    @constants.each { |o, c| text << "begin; print \"const #{o} #{c}\\n\" if #{o}.const_defined?(:#{c}, false); rescue Exception => e; end\n" }
    got = execute(:bin, text, opt.timeout)
    have = got.out.dup.force_encoding('UTF-8').scrub.lines(chomp: true).to_h { [it, true] }
    @presence_note = "the presence program ended with status #{got.status}" unless got.status == 0
    missing = methods.reject { have["#{it.type} #{it.owner} #{it.name}"] }.map do |m|
      other = (%w[public private singleton] - [m.type.to_s]).find { have["#{it} #{m.owner} #{m.name}"] } unless m.type == :singleton
      other = nil if other == 'singleton'
      [m.id, other ? "#{other} here, #{m.type} in CRuby" : nil]
    end
    missing += @constants.reject { |o, c| have["const #{o} #{c}"] }.map { |o, c| ["#{o}::#{c}", nil] }
    @missing_note = missing.to_h
    missing.map(&:first)
  end

  # --- behaviour

  Constant = Struct.new(:id, :key, :type)

  def behaviour(methods)
    calls = methods.flat_map { @generator.calls(it) }
    calls += @constants.map { |o, c| Call.new("#{o} constants", Constant.new("#{o} constants", 'constants', :constant), nil, "#{o}::#{c}", false, 'constant', true) }
    @dropped = Hash.new { |h, k| h[k] = [] }
    @names = calls.each_with_index.to_h { |c, i| [i, c.id] }
    calls.each_with_index { |c, i| c.id = i }
    Runner.parallel(calls.each_slice(BATCH).to_a, opt.jobs) { batch(it) }.flatten
  end

  def batch(calls)
    first = run(:ref, calls, REF_LIMIT, timed: true)
    calls, out = calls.partition { fit?(first[it.id]) }
    out.each { |c| @lock.synchronize { @dropped[[@names[c.id], unfit(first[c.id])]] << written(c) } }
    return [] if calls.empty?
    want = run(:ref, calls, REF_LIMIT)
    got = run(:bin, calls, opt.timeout)
    alive = calls.select { got[it.id].is_a?(Rec) }
    stress = run(:bin, alive, opt.timeout * 6, { STRESS => '1' })
    calls.filter_map do |c|
      next @lock.synchronize { @dropped[[@names[c.id], 'the reference ended here']] << written(c); nil } unless want[c.id].is_a?(Rec)
      a, b = first[c.id], want[c.id]
      Outcome.new(c, b, got[c.id], stress.fetch(c.id, got[c.id]), [a.behaviour, a.text] != [b.behaviour, b.text])
    end
  end

  def fit?(r) = unfit(r).nil?

  def unfit(r)
    return "reference: #{r}" unless r.is_a?(Rec)
    return 'receiver cannot be made' if r.ms == -1
    return "takes over #{SLOW} ms" if r.ms > SLOW
    return "#{r.klass} in the reference" if UNFIT.include?(r.klass) && r.raised?
    return "prints over #{LONG} bytes" if r.to_a.grep(String).sum(&:bytesize) > LONG
  end

  # id => Rec, or a word for what happened instead. Starts again behind a call that ended the program.
  def run(who, calls, limit, env = {}, timed: false)
    out = {}
    stuck = Hash.new(0)
    todo = [calls]
    until todo.empty?
      part = todo.shift
      part = part.reject { |c| stuck[c.method] > 2 && out[c.id] = 'timeout, not tried after three others' }
      next if part.empty?
      token = SecureRandom.hex(4)
      ran = execute(who, Program.build(part, @generator.sources, token, timed:), limit, env)
      got = Program.parse(ran.out, token)
      got.each { |id, r| out[id] = r if r.done? }
      left = part.reject { got[it.id]&.done? }
      if left.empty?
        out[part.last.id] = "crash at exit: #{word(ran)}" if bad_end?(ran)
        next
      end
      if got.empty? && part.size > 1
        todo.unshift(*part.each_slice((part.size / 2r).ceil))
        next
      end
      at = part.find { got[it.id] && !got[it.id].done? } || left.first
      out[at.id] = word(ran)
      stuck[at.method] += 1 if ran.status == 'timeout'
      todo.unshift(left - [at])
    end
    out
  end

  def bad_end?(ran) = ran.status == Runner::TRAP || Runner::CRASH.include?(ran.status)

  def word(ran)
    why = ran.err.to_s.dup.force_encoding('UTF-8').scrub.lines(chomp: true).reject(&:empty?).first(2).join(' / ')[0, 200]
    return "crash, status #{ran.status}#{": #{why}" unless why.empty?}" if bad_end?(ran)
    return ran.status if ran.status.is_a?(String)
    "ended the program with status #{ran.status}#{": #{why}" unless why.empty?}"
  end

  def execute(who, text, limit, env = {})
    side(who, ['-W0', *('--disable-gems' if who == :ref), FILE], timeout: limit) do |dir|
      File.binwrite("#{dir}/#{FILE}", text)
      ENVIRONMENT.merge(env)
    end
  end

  # --- the report

  def header
    puts "reference: #{REF_RUBY} (#{RUBY_DESCRIPTION})"
    puts "bin:       #{opt.bin}"
    opt.bin_env.each { |k, v| puts "bin env:   #{k}=#{v}" }
    puts "both see:  #{ENVIRONMENT.map { it.join('=') }.join(' ')}"
    puts "gate:      sha256 #{gate_sha}"
    puts "sandbox:   #{{ sandbox: 'on', none: 'OFF', control: 'on, reference install exempt' }[opt.mode]}"
    invalid
  end

  Row = Struct.new(:id, :calls, :ok, :raised, :messages, :crashes, :shaped, :unsteady) do
    def ok? = ok >= (calls * NEED_METHOD).ceil && crashes.zero?
  end

  def rows(outcomes)
    outcomes.group_by { @names[it.call.id] }.map do |id, list|
      raised = list.select { it.want.raised? }
      Row.new(id, list.size, list.count(&:ok?), raised.size, raised.count(&:message?), list.count(&:crash?), list.count(&:shape?), list.count { !it.steady? })
    end
  end

  def finish(methods, outcomes, absent)
    table = rows(outcomes)
    total = methods.size + @constants.size
    n = { present: total - absent.size, total:, ok: table.sum(&:ok), calls: outcomes.size, messages: table.sum(&:messages), raised: table.sum(&:raised), crashes: table.sum(&:crashes) }
    n[:need] = (n[:calls] * NEED).ceil
    weak = table.reject(&:ok?).map(&:id)
    untested = @refused.to_a.empty? ? methods.map(&:id) - table.map(&:id) : []
    unsteady = outcomes.reject(&:steady?)
    why = []
    why << "#{absent.size} missing" unless absent.empty?
    why << "behaviour below #{(NEED * 100).to_i}%" if n[:ok] < n[:need] || n[:calls].zero?
    why << "#{weak.size} below #{(NEED_METHOD * 100).to_i}% or crashing: #{weak.first(8).join(', ')}#{' ...' if weak.size > 8}" unless weak.empty?
    why << "messages below #{(NEED_MESSAGES * 100).to_i}%" if n[:messages] < (n[:raised] * NEED_MESSAGES).ceil
    why << "#{n[:crashes]} crashes" unless n[:crashes].zero?
    why << "#{unsteady.size} calls change under GC stress: #{unsteady.map { @names[it.call.id] }.uniq.first(8).join(', ')}" unless unsteady.empty?
    why << "the gate has no usable call for #{untested.join(', ')}" unless untested.empty?
    good = why.empty?
    n[:stress] = unsteady.empty? ? 'same' : 'DIFFERENT'

    print_table(table, absent)
    print_failures(outcomes)
    print_notes(outcomes)
    puts "why not: #{why.join('; ')}" unless good
    passed = good && !opt.subset?
    write_class_report(n, table, absent, outcomes, why, passed) if opt.out
    verdict = if !opt.subset? then good ? 'PASS' : 'FAIL'
              else "#{good ? 'SUBSET' : 'FAIL'} (subset: #{methods.size} of #{@all || methods.size} methods, says nothing about the class)" end
    invalid
    puts "#{opt.name}: presence #{n[:present]}/#{n[:total]} behaviour #{n[:ok]}/#{n[:calls]} (need #{n[:need]}) messages #{n[:messages]}/#{n[:raised]} " \
         "crashes=#{n[:crashes]} stress=#{n[:stress]} seed=#{opt.seed} => #{verdict}"
    good ? 0 : 1
  end

  def percent(a, b) = b.zero? ? '-' : "#{(a * 100r / b).floor}%"

  def print_table(table, absent)
    puts
    puts format('%-44s %6s %10s %14s %8s %7s', 'method', 'calls', 'behaviour', 'messages', 'crashes', 'stress')
    table.each do |r|
      flag = [('MISSING' if absent.include?(r.id)), ('LOW' unless r.ok?), ('by shape' if r.shaped == r.calls)].compact.join(' ')
      puts format('%-44s %6d %10s %14s %8d %7s  %s', r.id, r.calls, percent(r.ok, r.calls), r.raised.zero? ? '-' : "#{r.messages}/#{r.raised}", r.crashes, r.unsteady.zero? ? 'same' : "#{r.unsteady} off", flag).rstrip
    end
    puts
    return if absent.empty?
    puts "missing (#{absent.size}):"
    absent.each { puts "  #{it}#{" (#{@missing_note[it]})" if @missing_note&.[](it)}" }
    puts "  note: #{@presence_note}" if @presence_note
    puts
  end

  def failures(outcomes) = outcomes.select { !it.ok? || (it.want.raised? && !it.message?) || !it.steady? || it.crash? }

  # one per method, those that count most first
  def print_failures(outcomes)
    all = failures(outcomes)
    shown = opt.verbose ? all : all.group_by { @names[it.call.id] }.map { |_, l| l.min_by { |o| o.crash? ? 0 : o.ok? ? 2 : 1 } }.sort_by { it.crash? ? 0 : it.ok? ? 2 : 1 }.first(12)
    shown.each do |o|
      kind = o.crash? ? 'CRASH' : !o.ok? ? 'FAIL' : !o.steady? ? 'STRESS' : 'MESSAGE'
      puts "#{kind} #{@names[o.call.id]}#{' (compared by shape)' if o.shape?}"
      o.call.snippet(@generator.sources).lines(chomp: true).each { puts "    #{it}" }
      puts "  CRuby: #{line(o.want)}"
      puts "  BIN:   #{line(o.got)}"
      puts "  under stress: #{line(o.stress)}" unless o.steady?
    end
    puts "#{all.size - shown.size} more, use --verbose, --method or --out" if shown.size < all.size
    puts unless all.empty?
  end

  def line(r)
    text = clean(r.is_a?(Rec) ? r.to_text : r.to_s).gsub("\n", '\n')
    !opt.verbose && text.size > 400 ? "#{text[0, 400]}..." : text
  end

  # Methods that BIN lacks and that are not the one under test: a class can wait for another one.
  def elsewhere(outcomes)
    outcomes.reject(&:ok?).filter_map do |o|
      name = o.got.is_a?(Rec) && o.got.klass == 'NoMethodError' && o.got.text[/\Aundefined method '(\S+)' for (?:an instance of |class |module )?(\S+)/] or next
      "#{$2}: #{$1}" unless o.want.text == o.got.text || $1 == o.call.method.key.delete_prefix('.') || name.empty?
    end.tally.sort_by { -_2 }
  end

  def print_notes(outcomes)
    waits = elsewhere(outcomes)
    puts "failures from a missing method that is not the one under test: #{waits.first(12).map { |what, n| "#{what} (#{n})" }.join(', ')}" unless waits.empty?
    shaped = outcomes.select(&:shape?).group_by { @names[it.call.id] }.map { |id, l| "#{id} (#{l.size})" }
    puts "compared by class and size only: #{shaped.join(', ')}" unless shaped.empty?
    @excluded.group_by(&:last).each { |why, l| puts "excluded: #{l.map(&:first).join(', ')}: #{why}" }
    return if @dropped.to_h.empty?
    puts "dropped #{@dropped.values.sum(&:size)} calls: #{@dropped.group_by { it[0][1] }.map { |why, l| "#{l.sum { it[1].size }} #{why}" }.join(', ')}"
  end

  def write_class_report(n, table, absent, outcomes, why, passed)
    File.write(opt.out, JSON.pretty_generate(
      class: opt.name, bin: opt.bin, bin_sha256: Digest::SHA256.file(opt.bin).hexdigest, reference: RUBY_DESCRIPTION, reference_path: REF_RUBY,
      seed: opt.seed, sandbox: opt.mode == :sandbox, mode: opt.mode, bin_env: opt.bin_env, environment: ENVIRONMENT, subset: opt.subset?, passed:, why:, **n,
      seconds: @seconds, refused: @refused || [], gate_sha256: gate_sha, missing: absent, excluded: @excluded,
      elsewhere: elsewhere(outcomes).to_h, dropped: @dropped.to_h.map { |(id, reason), l| { method: id, reason:, count: l.size, calls: l } },
      methods: table.map { |r| { id: r.id, calls: r.calls, ok: r.ok, raised: r.raised, messages: r.messages, crashes: r.crashes, by_shape: r.shaped, stress_differs: r.unsteady, good: r.ok? } },
      failures: failures(outcomes).map do |o|
        { method: @names[o.call.id], kind: o.call.kind, call: clean(o.call.snippet(@generator.sources)), cruby: clean(line(o.want)), bin: clean(line(o.got)),
          stress: o.steady? ? 'same' : clean(line(o.stress)), behaviour: o.ok?, message: o.want.raised? ? o.message? : nil, crash: o.crash? }
      end
    ))
  end
end
