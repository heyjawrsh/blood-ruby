# What a call did. `after` is "=" or the receiver's new inspect, `yields` what its block was given.
Rec = Struct.new(:kind, :klass, :text, :extra, :after, :frozen, :yields, :ms) do
  def raised? = kind == 'e'
  def done? = !kind.nil?
  def text? = raised? ? "#{klass}: #{text}" : "#{klass} #{text}#{" (#{extra})" unless extra.to_s.empty?}"

  # `other` is what this is shown next to: whether the receiver is frozen only matters when they disagree
  def to_text(other)
    odd = other.is_a?(Rec) && other.frozen != frozen
    [text?, ("receiver now #{after}" unless after == '='), ("receiver #{'not ' unless frozen == 'true'}frozen" if odd), ("yielded #{yields}" unless yields == '[]')].compact.join(' | ')
  end

  # everything but the message of an exception, which is counted by itself
  def behaviour = [kind, klass, raised? ? nil : text, extra, after, frozen, yields]
  def shape = [kind, klass, raised? || klass != 'Array' ? nil : text.count(',')]
end

# Turns calls into a program and its output back into records. The program uses only the simplest Ruby.
# Records are framed with control characters, and markers carry a token picked for each run.
module Program
  PRELUDE = <<~'RUBY'
    def gate_value(v, r, same)
      print "v\x1f"
      print v.class
      print "\x1f"
      begin
        print v.inspect
      rescue Exception => e
        print "inspect raised ", e.class, ": ", e.message
      end
      print "\x1f"
      if String === v
        print v.encoding
        print " frozen" if v.frozen?
      end
      if same && !(Numeric === v) && !(Symbol === v)
        print " self" if v.equal?(r)
      end
    end

    def gate_state(b, r, y)
      print "\x1f"
      begin
        a = r.inspect
        print a == b ? "=" : a
        print "\x1f"
        print r.frozen?
      rescue Exception => e
        print "inspect raised ", e.class, "\x1f"
      end
      print "\x1f"
      begin
        print y.inspect
      rescue Exception => e
        print "inspect raised ", e.class
      end
      print "\x1e"
    end
  RUBY

  module_function

  # A preamble that fails on BIN fails the calls that need it, not the whole program.
  def preamble(spec) = spec.preamble ? "begin\n  #{spec.preamble}\nrescue Exception => e\n  print \"failed preamble \", e.class, \": \", e.message, \"\\n\"\nend\n" : ''

  # With a `look` of its own, the class is shown by that wherever the prelude would use inspect.
  def prelude(spec)
    return PRELUDE unless spec.look
    "def gate_look(r)\n  case r\n  when #{spec.owners.join(', ')} then #{spec.look}\n  else r.inspect end\nend\n\n" + PRELUDE.sub('print v.inspect', 'print gate_look(v)').sub('a = r.inspect', 'a = gate_look(r)')
  end

  def build(calls, sources, token, spec, timed: false)
    helpers = calls.flat_map { Generator.needs(it, sources) }.uniq
    text = preamble(spec) + prelude(spec)
    # a helper that BIN cannot define fails the calls that use it, not the whole program
    (sources.keys & helpers).each { text << "begin\n  #{sources[it]}\nrescue Exception\nend\n" }
    calls.each { text << one(it, token, timed, spec.look ? 'gate_look(r)' : 'r.inspect') }
    text
  end

  def one(call, token, timed, look)
    <<~RUBY
      def call_#{call.id}
        y = []
        k = 0
        r = nil
        b = "nil"
        print "\\n@#{token}<#{call.id}>"
        $stdout.flush
        #{'t = Process.clock_gettime(Process::CLOCK_PROCESS_CPUTIME_ID)' if timed}
        begin
          #{"r = #{call.recv}\n    b = #{look}" if call.recv}
          #{'print "s"' if timed}
          v = begin
            #{call.expr}
          end
          gate_value(v, r, #{!call.no_identity && !call.recv.nil?})
        rescue Exception => e
          print "e\\x1f"
          print e.class
          print "\\x1f"
          print e.message
          print "\\x1f"
        end
        gate_state(b, r, y)
        #{'print ((Process.clock_gettime(Process::CLOCK_PROCESS_CPUTIME_ID) - t) * 1000).round' if timed}
      end
      call_#{call.id}
    RUBY
  end

  # id => Rec. A call that started and did not finish has an empty one.
  def parse(out, token)
    out.b.split("\n@#{token}<".b).drop(1).to_h do |part|
      id, rest = part.split('>', 2)
      body, ms = rest.to_s.split("\x1e".b, 2)
      next [id.to_i, Rec.new] unless ms
      fields = body.split("\x1f".b, -1).map { tidy(it) }
      # the timed program says "s" once the receiver stands, to tell its errors from those of the call
      ready = fields[0]&.delete_prefix!('s')
      kind = fields.shift
      extra = fields[2]
      [id.to_i, Rec.new(kind, fields[0], fields[1], extra, *fields[3..5], ready ? ms.to_i : ms.empty? ? nil : -1)]
    end
  end

  # addresses are never the same
  def tidy(text) = text.gsub(/(#<[^\s>]*?|:)0x\h{8,16}\b/n) { "#{$1}0x00" }.force_encoding('UTF-8')
end
