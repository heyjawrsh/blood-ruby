ClassOptions = Struct.new(:name, :bin, :seed, :out, :list, :methods, :calls, :jobs, :timeout, :verbose, :mode, :bin_env) do
  def self.parse(argv)
    o = new(seed: Random.new_seed % 10_000, methods: [], jobs: [Etc.nprocessors - 2, 2].max, timeout: 10.0, mode: :sandbox, bin_env: {})
    op = OptionParser.new do |p|
      p.banner = "usage: classes.rb CLASS BIN [options]\n       classes.rb CLASS --list\nCLASS: #{ClassSpec.names.join(' | ')}"
      p.on('--list', 'print every method with the number of calls it gets, and the calls with --verbose') { o.list = true }
      p.on('--classes', 'print the names of the supported classes and groups') { puts ClassSpec.names; exit }
      p.on('--method NAME', 'only this method: center, #center, .new or String#center. Repeatable') { o.methods << it }
      p.on('--calls N', Integer, "generated calls per method, normally #{ClassGate::CALLS}, more for some") { o.calls = it.clamp(1, 2000) }
      p.on('--verbose', 'show every failure, not the first per method') { o.verbose = true }
      p.on('--jobs N', Integer) { o.jobs = [it, 1].max }
      p.on('--seed N', Integer, 'replay the calls of an earlier run') { o.seed = it }
      p.on('--timeout SECS', Float, "processor time for one program of #{ClassGate::BATCH} calls, at most 10, six times that under stress") { o.timeout = it.clamp(0.1, 10.0) }
      p.on('--bin-env KEY=VAL', 'set a variable for BIN only, repeatable') do
        key, val = it.split('=', 2)
        raise OptionParser::InvalidArgument, 'want KEY=VAL' unless val && key.match?(/\A[A-Za-z_]\w*\z/)
        raise OptionParser::InvalidArgument, "#{key} is reserved" if key.match?(RESERVED_ENV) || key == 'TZ' || key == ClassGate::STRESS
        o.bin_env[key] = val
      end
      p.on('--out FILE', 'write a JSON report') { o.out = File.expand_path(it) }
      p.on('--no-sandbox', 'gate self-checks only, never a valid result') { o.mode = :none }
      p.on('--sandbox-control', 'gate self-checks only: sandbox on, reference install exempt') { o.mode = :control }
    end
    rest = op.parse(argv)
    refuse op.help unless ClassSpec.find(rest[0]) && (rest.size == 2 || (o.list && rest.size == 1))
    o.name = ClassSpec.find(rest[0]).name
    if (bin = rest[1])
      refuse "not an executable file: #{bin}" unless File.file?(bin) && File.executable?(bin)
      o.bin = File.realpath(bin)
    end
    o
  rescue OptionParser::ParseError => e
    warn e.message
    exit 2
  end

  # 2 is "could not run", as against 1 for "failed"
  def self.refuse(why)
    warn why
    exit 2
  end

  def rung = 'class' # for the sandbox profile: BIN may execute nothing but itself
  def subset? = !methods.empty? || !calls.nil?
end
