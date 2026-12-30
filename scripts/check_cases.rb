# Runs the programs in the tests under cli/ with CRuby and with dist/blood-ruby, and compares both with
# the output written there. `blood test` only says that a test failed, this says which program and how.
#   $(mise where ruby@4.1.0)/bin/ruby scripts/check_cases.rb cli/array_tests.blood
require "open3"

abort "needs Ruby 4.1.0, this is #{RUBY_VERSION}" unless RUBY_VERSION == "4.1.0"
ours = File.expand_path("../dist/blood-ruby", __dir__)
unescape = ->(text) { text.gsub(/\\(.)|\$\$/) { $1 ? { "n" => "\n", "t" => "\t" }.fetch($1, $1) : "$" } }
wrong = count = 0
ARGV.each do |file|
  File.read(file).scan(/^\s*\("((?:[^"\\]|\\.)*)", "((?:[^"\\]|\\.)*)"\),$/) do |code, want|
    count += 1
    code, want = unescape.(code), unescape.(want)
    runs = { "CRuby" => [{}, RbConfig.ruby], "ours" => [{}, ours], "ours, GC stress" => [{ "BLOOD_RUBY_GC_STRESS" => "1" }, ours] }
    outputs = runs.transform_values { |env, program| Open3.capture2e(env, program, "-W0", "-e", code)[0] }
    next if outputs.values.all?(want)
    wrong += 1
    puts "#{file}: #{code}", "  test: #{want}"
    outputs.each { |name, out| puts "  #{name}: #{out}" if out != want }
  end
end
puts "#{count} cases, #{wrong} wrong"
exit wrong == 0
