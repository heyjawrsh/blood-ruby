# Rungs syntax and ast: one case per source file. BIN gets a copy with a neutral name, because upstream
# paths such as test/prism/errors/ give the answer away.
class FileRung
  P = Ruby::Prism

  def initialize(gate) = @g = gate

  def run(cases) = @g.each_case(cases) { |c| check(c) }

  private

  def list(*globs)
    globs.flat_map { Dir["#{SRC}/#{it}"] }.select { File.file?(it) }.sort.map { |f| { id: f.delete_prefix("#{SRC}/"), at: "#{f.delete_prefix("#{SRC}/")}:1", file: f } }
  end

  def check(c)
    text = File.binread(c[:file])
    res = one(c, text, nil)
    return res unless res.ok
    one(c, Variant.file(text, Variant.rng(@g.opt.seed, c[:id]), broken: self.class::BROKEN_SHARE), 'variant')
  end

  def input(text)
    path = "#{@g.root}/in/#{SecureRandom.uuid}.rb"
    File.binwrite(path, text)
    yield path
  ensure
    FileUtils.rm_f(path)
  end
end

class SyntaxRung < FileRung
  BROKEN_SHARE = 0.5

  def cases = list('test/prism/fixtures/**/*.txt', 'test/prism/errors/**/*.txt', 'spec/ruby/language/**/*.rb', 'spec/mspec/lib/**/*.rb', 'basictest/test.rb')

  private

  def one(c, text, run)
    input(text) do |f|
      want, got = %i[ref bin].map { |who| @g.side(who, ['-W0', '-c', f]) }
      yes = ->(r) { r.status == 0 && r.out.include?('Syntax OK') }
      ok = yes[want] ? yes[got] : got.status == 1 && !got.out.include?('Syntax OK')
      @g.result(c, want, got, ok:, program: text, run:,
                note: yes[want] ? 'the reference accepts this file' : "the reference rejects this file: #{want.err.lines.first(6).join}")
    end
  end
end

class AstRung < FileRung
  BROKEN_SHARE = 0.2

  def cases
    list('test/prism/fixtures/**/*.txt', 'spec/ruby/language/**/*.rb', 'spec/mspec/lib/**/*.rb', 'basictest/test.rb', 'bootstraptest/*.rb')
      .select { P.parse(File.binread(it[:file])).success? }
  end

  # "type count" lines in byte order, or nil when the source has a syntax error
  def self.stats(text)
    r = P.parse(text)
    return unless r.success?
    n = Hash.new(0)
    Variant.each_node(r.value) { n[it.type.to_s] += 1 }
    n.sort.map { |type, count| "#{type} #{count}\n" }.join
  end

  private

  def one(c, text, run)
    stats = self.class.stats(text)
    want = Ran.new((stats || '').b, stats ? 0 : 1, '')
    got = input(text) { |f| @g.side(:bin, ['--ast-stats', f]) }
    @g.result(c, want, got, ok: got.out == want.out && got.status == want.status, program: text, run:, note: diff(want.out, got.out))
  end

  def diff(want, got)
    w, g = [want, got].map { |s| s.lines(chomp: true).to_h { |l| l.split(' ', 2) } }
    wrong = (w.keys | g.keys).sort.reject { w[it] == g[it] }.map { "#{it}: want #{w[it] || 'none'}, got #{g[it] || 'none'}" }
    return 'same counts, different order or format' if wrong.empty? && want != got
    wrong.first(12).join("\n") + (wrong.size > 12 ? "\n(#{wrong.size - 12} more types differ)" : '')
  end
end
