# Rungs mspec-easy and mspec-lang: spec/ruby/language under the unmodified mspec-run. BIN reports its own
# results here, so each file also runs from a canary copy where a random one in seven `.should ==` is
# flipped. An example counts only if BIN passes the real one and agrees with the reference on the flipped one.
# One that BIN skips, or hangs or dies in, has not passed.
class MspecRung
  # the files that need the fewest built-ins beyond mspec itself, measured by tracing 4.1.0
  EASY = %w[and safe comment encoding not regexp/empty_checks regexp/subexpression_call retry unless order regexp/interpolation
            range until heredoc regexp/anchors match private regexp/character_classes loop redo regexp/grouping regexp/repetition].freeze
  Report = Struct.new(:examples, :details, :ran, :distrust) # why no pass counts, or nil

  def initialize(gate) = @g = gate

  def cases
    files = self.files
    # `--only "if_spec.rb: ..."` needs that one file only
    files = files.select { |f| @g.opt.only.any? { it.start_with?("#{f}: ") } } unless @g.opt.only.empty? || @g.opt.filter
    @roots = %i[real canary].to_h { [it, copy] }
    flip(@roots[:canary])
    @want = both(:ref, files)
    unplaced = @want.values.flat_map(&:values).filter_map(&:distrust)
    unless unplaced.empty?
      warn "cannot tell what the reference skips: #{unplaced.first}"
      exit 2
    end
    @want.flat_map do |f, w|
      w[:real].examples.select { |_, v| counts?(v) }.map { |k, _| { id: "#{f}: #{k}", file: f, key: k, at: locate(f, k) } }
    end
  end

  def corpus = 'language'
  def base = "#{SRC}/spec/ruby/#{corpus}"
  def files = @g.opt.rung == 'mspec-easy' ? EASY.map { "#{it}_spec.rb" } : Dir["#{base}/**/*_spec.rb"].map { it.delete_prefix("#{base}/") }.sort
  def counts?(result) = result == :pass

  def run(cases)
    got = both(:bin, cases.map { it[:file] }.uniq)
    got.each { |f, g| g.each { |k, r| @g.crashed! if Runner.crash?(r.ran, @want[f][k].ran) } }
    cases.map do |c|
      w, g = @want[c[:file]], got[c[:file]]
      real = g[:real].examples[c[:key]] == w[:real].examples[c[:key]]
      ok = real && g[:canary].examples[c[:key]] == w[:canary].examples[c[:key]]
      k = real ? :canary : :real
      Result.new(id: c[:id], at: c[:at], ok:, run: k == :canary ? 'variant' : nil, program: source(c[:at], k),
                 want_out: "example result: #{w[k].examples[c[:key]] || 'none'}", want_status: w[k].ran.status,
                 got_out: "example result: #{g[k].examples[c[:key]] || 'none, the example never reported'}\n#{g[k].details[c[:key]]}",
                 got_status: g[k].ran.status, got_err: g[k].ran.err, note: (g[k].distrust if g[k].examples[c[:key]] == :untrusted))
    end
  end

  private

  def copy
    dir = "#{@g.root}/in/#{SecureRandom.uuid}"
    system('/bin/cp', '-cR', "#{SRC}/spec/ruby", dir, exception: true)
    dir
  end

  def flip(root)
    Dir["#{root}/language/**/*_spec.rb"].each do |f|
      rng = Variant.rng(@g.opt.seed, f.delete_prefix(root))
      File.binwrite(f, File.binread(f).gsub(/\.should ==/n) { rng.rand(7).zero? ? '.should_not ==' : it })
    end
  end

  def both(who, files)
    jobs = files.product(%i[real canary])
    reports = Runner.parallel(jobs, @g.opt.jobs) { |f, k| one(who, @roots[k], f) }
    jobs.zip(reports).each_with_object({}) { |((f, k), r), h| (h[f] ||= {})[k] = r }
  end

  def one(who, root, file)
    exe = who == :bin ? @g.opt.bin : REF_RUBY
    ran = @g.side(who, ["#{SRC}/spec/mspec/bin/mspec-run", '--print-skips', '-B', "#{root}/default.mspec", '-f', 's', "#{root}/language/#{file}"], timeout: 120.0) do |dir|
      { 'RUBY_EXE' => exe, 'SPEC_TEMP_DIR' => "#{dir}/t" }
    end
    read(ran, root, file)
  end

  def read(ran, root, file)
    examples, names = parse(ran.out)
    # the name is printed before the example runs, so without a line end it hung or died in there
    last = examples.keys.last
    examples[last] = :unfinished if examples[last] == :pass && ran.out.b.match?(/^- [^\n]*\z/n)
    distrust = skip(examples, ran.out, root, file)
    Report.new(examples, details(ran.out, names), ran, distrust)
  end

  # mspec reports a skipped example like one that passed, and lists it at the end by where its block starts. An entry
  # of that list that no example can be found for means that some example here did not pass, and not which. Then none
  # that looks passed is believed, and the reason is returned.
  def skip(examples, out, root, file)
    list, ending = out.dup.force_encoding('UTF-8').scrub.match(/^Skips:\n(.*?)(\n\n|\z)/m)&.captures
    return unless list
    entries = list.lines(chomp: true)
    tied = entries.map do |l|
      line = l =~ / in #{Regexp.escape(root)}\/(.+):(\d+)\z/ && its($1)[$2.to_i]
      line ? examples.keys.select { line.include?(%("#{name(it)}")) || line.include?("'#{name(it)}'") } : []
    end
    tied.flatten.each { examples[it] = :skip if examples[it] == :pass }
    skipped = examples.values.count(:skip)
    loose = entries.zip(tied).filter_map { |l, found| l if found.empty? }
    return if loose.empty? && entries.size.between?(1, skipped) && !ending.empty?
    examples.each { |k, v| examples[k] = :untrusted if v == :pass }
    why = if !loose.empty? then "no example is found for: #{loose.first.gsub("#{root}/", '')}"
          elsif ending.empty? || entries.empty? then 'the list is cut off'
          else "#{entries.size} skips for #{skipped} examples" end
    "none of the examples that #{file} printed as passed counts: it skips #{entries.size}, and #{why}"
  end

  # => { "context | example #n" => :pass or :fail }, { failure number => that key }
  def parse(out)
    found, names, seen, ctx, before = {}, {}, Hash.new(0), nil, ''
    out.dup.force_encoding('UTF-8').scrub.each_line(chomp: true) do |l|
      break if l.match?(/\A\d+\)\z|\AFinished in /)
      if l.start_with?('- ')
        name = l[2..].sub(/ \((?:FAILED|ERROR) - (\d+)\)\z/, '')
        number = $~ && $~[1]
        key, last = "#{ctx} | #{name}", found.keys.last
        # one example can report several failures, each on its own line
        if number && last && found[last] == :fail && last.start_with?("#{key} #") then names[number] = last
        else
          id = "#{key} ##{seen[key] += 1}"
          found[id] = number ? :fail : :pass
          names[number] = id if number
        end
      elsif !l.empty? && context?(l, before) then ctx = l
      end
      before = l
    end
    [found, names]
  end

  def context?(_line, _before) = true

  def details(out, names)
    out.dup.force_encoding('UTF-8').scrub.split(/^(\d+)\)$\n/).drop(1).each_slice(2).to_h do |n, body|
      [names[n], body.to_s.split(/^\s*$/).first.to_s.lines.first(12).join]
    end
  end

  def name(key) = key.split(' | ', 2).last.sub(/ #\d+\z/, '')

  # the `it` lines of a file under spec/ruby, by line number
  def its(path)
    (@its ||= {})[path] ||= File.binread("#{SRC}/spec/ruby/#{path}").force_encoding('UTF-8').scrub.lines
                                .each_with_index.filter_map { |l, i| [i + 1, l] if l.match?(/^\s*it\b/) }.to_h
  rescue Errno::ENOENT
    {}
  end

  # mspec's output has no line numbers, so find the `it "name"` text in the file or in the shared files
  def locate(file, key)
    name = name(key)
    @index ||= Hash.new { |h, f| h[f] = File.binread(f).force_encoding('UTF-8').scrub.lines }
    [file, *(@shared ||= Dir["#{base}/{shared,*/shared}/**/*.rb"].map { it.delete_prefix("#{base}/") })].each do |f|
      i = @index["#{base}/#{f}"].index { |l| l.match?(/^\s*it\b/) && l.include?(name) }
      return "spec/ruby/#{corpus}/#{f}:#{i + 1}" if i
    end
    "spec/ruby/#{corpus}/#{file}:1"
  end

  def source(at, kind)
    path, line = at.split(':')
    File.binread("#{@roots[kind]}/#{path.delete_prefix('spec/ruby/')}").force_encoding('UTF-8').scrub.lines[line.to_i - 1, 14].join
  end
end
