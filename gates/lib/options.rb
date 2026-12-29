require 'json'
require 'tmpdir'
require 'etc'
require 'fileutils'
require 'set'
require 'zlib'
require 'digest'
require 'optparse'
require 'securerandom'

GATES = File.expand_path('..', __dir__)
REF_RUBY = File.realpath(RbConfig.ruby)
SRC = File.realpath(ENV['GATE_REF'] || '/Users/jawrsh/Work/OSS/blood-ruby/.ref/ruby')

RUNGS = { # rung => share of cases that must pass
  'expr' => 1r, 'syntax' => 1r, 'ast' => 1r, 'lang' => 1r, 'basic' => 1r,
  'btest' => 95/100r, 'mspec-easy' => 1r, 'mspec-lang' => 90/100r
}.freeze

Options = Struct.new(:rung, :bin, :seed, :out, :list, :only, :filter, :jobs, :timeout, :verbose, :mode) do
  def self.parse(argv)
    o = new(seed: Random.new_seed % 10_000, only: [], jobs: [Etc.nprocessors - 2, 2].max, timeout: 30.0, mode: :sandbox)
    op = OptionParser.new do |p|
      p.banner = "usage: gate.rb RUNG BIN [options]\n       gate.rb RUNG --list\nRUNG: #{RUNGS.keys.join(' | ')}"
      p.on('--list', 'print every case id with its source location') { o.list = true }
      p.on('--only ID', 'run one case, repeatable') { o.only << it }
      p.on('--filter REGEX', 'run cases whose id matches') { o.filter = Regexp.new(it) }
      p.on('--verbose', 'show every failure in full') { o.verbose = true }
      p.on('--jobs N', Integer) { o.jobs = [it, 1].max }
      p.on('--seed N', Integer, 'replay the variants and canaries of an earlier run') { o.seed = it }
      p.on('--timeout SECS', Float, 'per case limit for BIN, at most 30') { o.timeout = it.clamp(0.1, 30.0) }
      p.on('--out FILE', 'write a JSON report') { o.out = File.expand_path(it) }
      p.on('--no-sandbox', 'gate self-checks only, never a valid result') { o.mode = :none }
      p.on('--sandbox-control', 'gate self-checks only: sandbox on, reference install exempt') { o.mode = :control }
    end
    rest = op.parse(argv)
    abort op.help unless RUNGS.key?(rest[0]) && (rest.size == 2 || (o.list && rest.size == 1))
    o.rung, bin = rest
    if bin
      abort "not an executable file: #{bin}" unless File.file?(bin) && File.executable?(bin)
      o.bin = File.realpath(bin)
    end
    o
  rescue OptionParser::ParseError, RegexpError => e
    warn e.message
    exit 2
  end

  def subset? = !only.empty? || !filter.nil?
end
