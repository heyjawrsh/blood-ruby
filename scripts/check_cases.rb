# Runs the programs in the tests under cli/ with CRuby and compares with the output written there.
#   $(mise where ruby@4.1.0)/bin/ruby scripts/check_cases.rb cli/array_tests.blood
require "open3"

abort "needs Ruby 4.1.0, this is #{RUBY_VERSION}" unless RUBY_VERSION == "4.1.0"
unescape = ->(text) { text.gsub(/\\(.)|\$\$/) { $1 ? { "n" => "\n", "t" => "\t" }.fetch($1, $1) : "$" } }
wrong = count = 0
ARGV.each do |file|
  File.read(file).scan(/^\s*\("((?:[^"\\]|\\.)*)", "((?:[^"\\]|\\.)*)"\),$/) do |code, want|
    count += 1
    out, = Open3.capture2e(RbConfig.ruby, "-W0", "-e", unescape.(code))
    next if out == unescape.(want)
    wrong += 1
    puts "#{file}: #{unescape.(code)}", "  test:  #{unescape.(want)}", "  CRuby: #{out}"
  end
end
puts "#{count} cases, #{wrong} wrong"
exit wrong == 0
