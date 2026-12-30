# Decides whether BIN implements one core class as CRuby does. See README.md, "The class gate".
#   ruby gates/classes.rb CLASS BIN [options]
# The list of methods and every expected result come from this same interpreter, in the same run.

if (want = ENV['GATE_RUBY']) && File.realpath(want) != File.realpath(RbConfig.ruby)
  exec(want, __FILE__, *ARGV)
end
abort "driver must be ruby 4.1.x, got #{RUBY_VERSION} at #{RbConfig.ruby} (set GATE_RUBY)" unless RUBY_VERSION.start_with?('4.1.')

require_relative 'lib/options'
require_relative 'lib/sandbox'
require_relative 'lib/runner'
require_relative 'lib/variant'
require_relative 'lib/report'
require_relative 'lib/classes/spec'
require_relative 'lib/classes/options'
require_relative 'lib/classes/pools'
require_relative 'lib/classes/generator'
require_relative 'lib/classes/program'
require_relative 'lib/classes/exclusions'
require_relative 'lib/classes/gate'
%w[specs usual].each { |d| Dir["#{__dir__}/lib/classes/#{d}/*.rb"].sort.each { require it } }

$stdout.sync = true
opt = ClassOptions.parse(ARGV)
Dir.mktmpdir('gate') do |tmp|
  root = File.realpath(tmp)
  %w[in ref bin].each { Dir.mkdir("#{root}/#{it}") }
  exit ClassGate.new(opt, root).call
end
