# Black-box conformance gates for Blood Ruby. See README.md.
#   ruby gates/gate.rb RUNG BIN [options]
# Expected results come from running this same interpreter on the same input, in the same run.

if (want = ENV['GATE_RUBY']) && File.realpath(want) != File.realpath(RbConfig.ruby)
  exec(want, __FILE__, *ARGV)
end
abort "driver must be ruby 4.1.x, got #{RUBY_VERSION} at #{RbConfig.ruby} (set GATE_RUBY)" unless RUBY_VERSION.start_with?('4.1.')

require_relative 'lib/options'
require_relative 'lib/sandbox'
require_relative 'lib/runner'
require_relative 'lib/variant'
require_relative 'lib/btest'
require_relative 'lib/files'
require_relative 'lib/basic'
require_relative 'lib/mspec'
require_relative 'lib/mspec_tree'
require_relative 'lib/report'

$stdout.sync = true
opt = Options.parse(ARGV)
Dir.mktmpdir('gate') do |tmp|
  root = File.realpath(tmp)
  %w[in ref bin].each { Dir.mkdir("#{root}/#{it}") }
  begin
    exit Gate.new(opt, root).call
  ensure
    FileUtils.chmod_R('u+rwx', root, force: true)
  end
end
