# Copies Prism out of a ruby/ruby checkout and renders its templates.
#   ruby tools/vendor_prism.rb PATH_TO_RUBY_CHECKOUT
# Run with CRuby 4.1.0. Dev time only: the results are committed.
require 'fileutils'

abort "needs CRuby 4.1.0, got #{RUBY_VERSION}" unless RUBY_VERSION == '4.1.0'
checkout = File.expand_path(ARGV.fetch(0) { abort 'usage: vendor_prism.rb PATH_TO_RUBY_CHECKOUT' })
tag = IO.popen(%w[git describe --tags --exact-match], chdir: checkout, &:read).strip
abort "#{checkout} is at #{tag.inspect}, not v4.1.0" unless tag == 'v4.1.0'

SOURCE = "#{checkout}/prism"
VENDOR = File.expand_path('../prism/vendor', __dir__)

# The parser and the serializer. Left out: the CRuby extension, the C++ headers, JSON, pretty print.
TEMPLATES = %w[
  include/prism/ast.h include/prism/internal/diagnostic.h
  src/diagnostic.c src/node.c src/serialize.c src/tokens.c
].freeze

FileUtils.rm_rf(["#{VENDOR}/prism", "#{VENDOR}/generated"])
files = Dir.glob('{*,internal/*,compiler/*}.{c,h}', base: SOURCE) - %w[extension.c extension.h]
files += %w[config.yml templates/template.rb] + TEMPLATES.map { "templates/#{_1}.erb" }
files.each do |file|
  FileUtils.mkdir_p(File.dirname("#{VENDOR}/prism/#{file}"))
  FileUtils.cp("#{SOURCE}/#{file}", "#{VENDOR}/prism/#{file}", preserve: false)
end

load "#{VENDOR}/prism/templates/template.rb"
TEMPLATES.each do |name|
  Ruby::Prism::Template.render(name, write_to: "#{VENDOR}/generated/#{name.sub(%r{\A(?:include|src)/(?:prism/)?}, 'prism/')}")
end
puts "vendored #{files.size} files from #{tag}, rendered #{TEMPLATES.size}"
