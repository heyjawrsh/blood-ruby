# Keeps BIN away from every real Ruby: static checks on the file, then a sandbox-exec profile.
module Sandbox
  EXEC = '/usr/bin/sandbox-exec'
  SHELL = %w[/bin/sh /bin/bash /bin/echo /bin/rm].freeze
  TOOLS = (SHELL + %w[/bin/cat /bin/ls /bin/sleep /usr/bin/env /usr/bin/true /usr/bin/false]).freeze
  EXECS = Hash.new([].freeze).merge('basic' => SHELL, 'btest' => TOOLS, 'mspec-easy' => TOOLS, 'mspec-lang' => TOOLS,
                                    'mspec-core' => TOOLS, 'mspec-lib' => TOOLS).freeze
  CORPUS = %w[bootstraptest basictest test/prism spec].freeze

  # Entry points of CRuby and mruby, plus one string that stays in a stripped CRuby binary.
  SYMBOLS = %w[ruby_init ruby_setup ruby_sysinit ruby_options ruby_run_node ruby_exec_node rb_eval_string
               rb_eval_string_protect rb_load_file mrb_open mrb_load_string mrb_load_nstring].freeze
  # macOS ships libruby 2.6 inside the dyld shared cache, where no sandbox rule can see it being loaded.
  # So BIN may not name a loader or that library. A Blood binary links libSystem only and names neither.
  LOADERS = %w[dlopen dlopen_from dlopen_preflight NSAddImage CFBundleLoadExecutable].freeze
  MARKER = 'YARVInstructionSequence/SimpleDataFormat'

  module_function

  # Every Ruby install found on this machine, as real paths.
  def installs
    home = Dir.home
    data = [ENV['MISE_DATA_DIR'], "#{home}/.local/share/mise", "#{home}/.asdf"].compact
    brew = %w[/opt/homebrew /usr/local]
    names = '{ruby,jruby,truffleruby,truffleruby+graalvm,mruby,picoruby,natalie,artichoke}'
    globs = data.map { "#{it}/installs/#{names}" } +
            brew.flat_map { ["#{it}/{opt,Cellar}/{ruby,ruby@*,jruby,truffleruby,mruby,ruby-build}", "#{it}/Library/Homebrew/vendor/portable-ruby", "#{it}/lib/ruby"] } +
            %W[#{home}/.rbenv #{home}/.rvm #{home}/.rubies #{home}/.gem #{home}/.local/share/gem /opt/rubies /usr/local/rvm /usr/local/rbenv
               /Library/Ruby /System/Library/Frameworks/Ruby.framework /usr/lib/ruby
               /usr/bin/{ruby,irb,erb,gem,rake,rdoc,ri,bundle,bundler}]
    found = globs.flat_map { Dir.glob(it) }
    found << prefix(REF_RUBY)
    ENV['PATH'].to_s.split(':').each { |d| found << prefix("#{d}/ruby") if File.file?("#{d}/ruby") }
    found.map { File.realpath(it) }.uniq.then { |all| all.reject { |p| all.any? { |q| p != q && p.start_with?("#{q}/") } } }.sort
  end

  # bin/ruby => its install directory when that looks like one, otherwise the file itself
  def prefix(ruby)
    real = File.realpath(ruby)
    dir = File.expand_path('../..', real)
    Dir.exist?("#{dir}/lib/ruby") && dir != '/usr' ? dir : real
  end

  # Reasons to refuse BIN before running it.
  def static_problems(bin)
    bad = installs.filter_map { "BIN is inside a Ruby install: #{it}" if bin == it || bin.start_with?("#{it}/") }
    IO.popen(['/usr/bin/otool', '-L', bin], err: File::NULL, &:read).lines.drop(1).each do |l|
      lib = l[/\A\s+(\S.*?) \(/, 1] or next
      if lib.match?(/libruby|Ruby\.framework|libmruby/i) then bad << "BIN links #{lib}"
      elsif !lib.start_with?('/usr/lib/') then bad << "BIN links #{lib}, only libraries in /usr/lib are allowed"
      end
    end
    bytes = File.binread(bin)
    SYMBOLS.each { bad << "BIN contains the symbol #{it}" if bytes.match?(/\0_?#{it}\0/n) }
    LOADERS.each { bad << "BIN can load code at run time: #{it}" if bytes.match?(/\0_?#{it}\0/n) }
    bad << 'BIN names a libruby file' if bytes.match?(%r{libruby[\w.-]*\.dylib|Ruby\.framework}n)
    bad << "BIN contains CRuby's own string #{MARKER}" if bytes.include?(MARKER)
    bad
  end

  # Later rules win. `frozen` paths sit inside `work` but BIN may not change them.
  def profile(rung:, bin:, work:, frozen: [], exempt: nil)
    q = ->(p) { %("#{p.gsub(/["\\]/) { "\\#{it}" }}") }
    lit = ->(ps) { ps.map { "(literal #{q[it]})" }.join(' ') }
    sub = ->(ps) { ps.map { "(subpath #{q[it]})" }.join(' ') }
    refs = [SRC, *Dir.glob("#{File.dirname(SRC)}/{gates,mspec,prism,spec}").map { File.realpath(it) }]
    <<~SB
      (version 1)
      (allow default)
      ; no service, socket or signal may reach a process outside this sandbox
      (deny network*)
      (deny mach-lookup)
      (allow mach-lookup (global-name "com.apple.system.opendirectoryd.libinfo") (global-name "com.apple.system.notification_center"))
      (deny appleevent-send)
      (deny job-creation)
      (deny signal)
      (allow signal (target same-sandbox))
      (deny file-write*)
      (allow file-write* #{sub[[work]]} (literal "/dev/null") (literal "/dev/tty") (literal "/dev/dtracehelper"))
      #{"(deny file-write* #{lit[frozen]})" unless frozen.empty?}
      ; of the reference checkout only the test corpora are readable
      (deny file-read-data #{sub[refs]})
      (allow file-read-data #{lit[[SRC]]} #{sub[CORPUS.map { "#{SRC}/#{it}" }]})
      (deny process-exec*)
      (allow process-exec* #{lit[[bin, *EXECS[rung], *frozen]]})
      (deny file-map-executable)
      (allow file-map-executable (subpath "/usr/lib") (subpath "/System") #{lit[[bin, *EXECS[rung]]]})
      (deny process-exec* file-map-executable file-read* #{sub[installs]})
      #{"(allow process-exec* file-map-executable file-read* #{sub[[exempt]]})\n(allow file-read-metadata)" if exempt}
    SB
  end

  NULL = { in: File::NULL, out: File::NULL, err: File::NULL }.freeze

  def works!
    return if system(EXEC, '-p', '(version 1)(allow default)', '/usr/bin/true', **NULL)
    warn 'sandbox-exec does not work here (already inside a sandbox?), so no valid result is possible'
    exit 2
  end

  # The sandbox must work here, and must stop the reference itself, before any score means anything.
  def probe!(profile_path)
    works!
    return unless system(EXEC, '-f', profile_path, REF_RUBY, '-e', 'exit 0', **NULL)
    warn 'the sandbox let the reference ruby run: refusing to score'
    exit 2
  end
end
