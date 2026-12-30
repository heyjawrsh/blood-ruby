# Rung basic: basictest/test.rb is one program that prints a line per check. BIN runs it twice, once as
# it is and once with random checks negated, so printing "ok 1" to "ok 894" from memory fails.
class BasicRung
  LINE = /^(?:ok \d+|not ok.*? \d+(?= -- )|not ok\/test: .*|end of test\(test: \d+\))/

  def initialize(gate) = @g = gate

  def cases
    text = File.binread("#{SRC}/basictest/test.rb")
    @text = { real: text, canary: canary(text) }
    @want = @text.to_h { |k, t| [k, execute(:ref, t)] }
    @lines = @want.transform_values { lines(it) }
    abort 'the reference printed a different number of lines on the canary copy' unless @lines[:real].size == @lines[:canary].size
    seen = Hash.new(0)
    @want[:real].out.force_encoding('UTF-8').scrub.each_line.grep(LINE).map.with_index do |l, i|
      no = l[/test\.rb:(\d+)/, 1]
      at = no ? "test.rb:#{no}" : 'test.rb:end'
      n = (seen[at] += 1)
      { id: n == 1 ? at : "#{at}##{n}", at: "basictest/#{no ? at : 'test.rb:2366'}", line: no.to_i, index: i }
    end
  end

  def run(cases)
    got = @text.to_h { |k, t| [k, execute(:bin, t)] }
    have = got.transform_values { lines(it) }
    tally = have.transform_values(&:tally)
    nth = @lines.transform_values { |ls| s = Hash.new(0); ls.map { s[it] += 1 } }
    got.each { |k, r| @g.crashed! if Runner.crash?(r, @want[k]) }
    cases.map do |c|
      i = c[:index]
      bad = @lines.keys.find { |k| tally[k].fetch(@lines[k][i], 0) < nth[k][i] }
      # the closing line also vouches for the whole output: nothing extra, same exit status
      bad ||= @lines.keys.find { |k| have[k].tally != @lines[k].tally || got[k].status != @want[k].status } if i == @lines[:real].size - 1
      k = bad || :real
      last = have[k].last
      Result.new(id: c[:id], at: c[:at], ok: !bad, run: k == :canary ? 'variant' : nil,
                 program: c[:line].zero? ? '(whole file)' : @text[k].lines[[c[:line] - 4, 0].max...c[:line]].join,
                 want_out: @lines[k][i], want_status: @want[k].status,
                 got_out: "#{have[k].size} result lines, last one #{last.inspect}", got_status: got[k].status, got_err: got[k].err)
    end
  end

  private

  def lines(ran) = ran.out.dup.force_encoding('UTF-8').scrub.scan(LINE)

  # Negate the condition of a random one in seven test_ok calls.
  def canary(text)
    rng = Variant.rng(@g.opt.seed, 'basic')
    spots = []
    Variant.each_node(Ruby::Prism.parse(text).value) do |n|
      next unless n.is_a?(Ruby::Prism::CallNode) && n.name == :test_ok && (arg = n.arguments&.arguments&.first)
      spots << arg.location if !arg.is_a?(Ruby::Prism::SplatNode) && rng.rand(7).zero?
    end
    out = text.dup
    # insert from the end backwards: one test_ok call sits inside the arguments of another
    spots.flat_map { [[it.start_offset, '!('], [it.end_offset, ')']] }.sort_by { |at, _| -at }.each { |at, s| out.insert(at, s) }
    out
  end

  # test.rb runs ./miniruby. The wrapper sits in BIN's directory but the sandbox keeps BIN from changing it.
  def execute(who, text)
    home = "#{@g.root}/in/#{SecureRandom.uuid}"
    Dir.mkdir(home)
    File.binwrite("#{home}/test.rb", text)
    dir = who == :bin ? @g.basic_dir : Dir.mktmpdir('c', "#{@g.root}/ref")
    FileUtils.mkdir_p(dir)
    mini = "#{dir}/miniruby"
    File.write(mini, "#!/bin/sh\nexec '#{who == :bin ? @g.opt.bin : REF_RUBY}' \"$@\"\n")
    File.chmod(0o755, mini)
    @g.side(who, ['-W1', "#{home}/test.rb"], dir:, timeout: 300.0)
  end
end
