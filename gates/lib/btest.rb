# Rungs expr, lang and btest: cases taken from bootstraptest/ by loading the upstream files with
# recording stubs in place of their assert_* helpers.
CASES = []
def _rec(kind, src, **h) = (l = caller_locations(2, 1)[0]; CASES << { kind:, src:, at: "#{File.basename(l.path)}:#{l.lineno}", kw: {}, **h })
def assert_equal(e, s, m = '', opt = '', **kw) = _rec(:equal, s, expected: e, opt:, kw:)
def assert_match(e, s, m = '', **kw) = _rec(:match, s, expected: e, kw:)
def assert_not_match(e, s, m = '') = _rec(:not_match, s, expected: e)
def assert_valid_syntax(s, m = '') = _rec(:valid_syntax, s, opt: '-c')
def assert_normal_exit(s, *r, timeout: nil, **kw) = _rec(:normal_exit, s, ignore: r[1] || [])
def assert_finish(t, s, m = '') = _rec(:finish, s)
def show_limit(*) = nil
def flunk(*) = nil
def target_platform = RUBY_PLATFORM
def yjit_enabled? = false
def zjit_enabled? = false

class BtestRung
  EXPR = %i[program_node statements_node call_node arguments_node integer_node float_node true_node false_node nil_node
            parentheses_node string_node symbol_node local_variable_read_node local_variable_write_node and_node or_node
            if_node else_node].to_set.freeze
  LANG = (EXPR + %i[
    rational_node imaginary_node interpolated_string_node interpolated_symbol_node embedded_statements_node array_node hash_node
    assoc_node range_node unless_node while_node until_node self_node begin_node global_variable_read_node global_variable_write_node
    defined_node break_node next_node local_variable_operator_write_node local_variable_or_write_node local_variable_and_write_node
    def_node parameters_node required_parameter_node optional_parameter_node rest_parameter_node required_keyword_parameter_node
    optional_keyword_parameter_node keyword_rest_parameter_node block_parameter_node block_node block_parameters_node
    block_argument_node lambda_node yield_node return_node splat_node class_node module_node constant_read_node constant_write_node
    constant_path_node instance_variable_read_node instance_variable_write_node instance_variable_operator_write_node super_node
    forwarding_super_node case_node when_node keyword_hash_node assoc_splat_node multi_write_node multi_target_node
    local_variable_target_node singleton_class_node implicit_rest_node rescue_node ensure_node rescue_modifier_node retry_node
    redo_node class_variable_read_node class_variable_write_node]).freeze
  SYSTEM = /Thread|Fiber|Process|IO|GC|Signal|ObjectSpace|Tempfile|Dir|File|fork|trap|eval|binding|set_trace_func|RubyVM|TracePoint|Encoding|autoload|Marshal|Regexp|Ractor|sleep|require|`/

  def initialize(gate) = @g = gate

  def cases
    verbose, $VERBOSE = $VERBOSE, nil
    Dir["#{SRC}/bootstraptest/test_*.rb"].sort.reject { it =~ /ractor|yjit/ }.each { load it }
    $VERBOSE = verbose
    seen = Hash.new(0)
    all = CASES.reject { it[:src] =~ /set_trace_func|RubyVM/ }.each do |c|
      n = (seen[c[:at]] += 1)
      c[:id] = n == 1 ? c[:at] : "#{c[:at]}##{n}"
      c[:shape] = c[:kind] == :equal && shape(c[:src])
    end
    return all if @g.opt.rung == 'btest'
    picked = all.select { it[:shape] == :expr || (@g.opt.rung == 'lang' && it[:shape]) }
    # Most cases print a constant such as "true". The negated twin stops a program that always prints it.
    picked + picked.select { it[:expected] == 'true' }.map { it.merge(id: "#{it[:id]}!", src: "!(begin; #{it[:src]}; end)", expected: nil) }
  end

  # :expr, :lang or nil: the smallest rung whose node types cover the source
  def shape(src)
    return if src =~ SYSTEM
    r = Ruby::Prism.parse(src)
    return unless r.success?
    types, plain = Set.new, true
    Variant.each_node(r.value) do |n|
      types << n.type
      plain = false if n.is_a?(Ruby::Prism::ConstantReadNode) || (n.is_a?(Ruby::Prism::CallNode) && n.receiver.nil?)
    end
    return :expr if plain && types.subset?(EXPR)
    :lang if types.subset?(LANG)
  end

  def run(cases) = @g.each_case(cases) { |c| check(c) }

  private

  def check(c)
    want = side(:ref, c, c[:src])
    # a loaded machine can upset the reference on a timing case, so give it a second try
    want = side(:ref, c, c[:src]) if c[:kind] == :equal && c[:expected] && want.out != c[:expected].b
    got = side(:bin, c, c[:src])
    res = @g.result(c, want, got, ok: verdict(c, want, got), program: text(c, c[:src]), expected: describe(c, want))
    return res unless res.ok && c[:shape]
    src, want = variant(c, want)
    return res unless src
    got = side(:bin, c, src)
    @g.result(c, want, got, ok: got.out == want.out && got.status == want.status, program: text(c, src), run: 'variant')
  end

  def verdict(c, want, got)
    text = got.out.dup.force_encoding('UTF-8').scrub
    case c[:kind]
    when :equal then got.out == want.out && got.status == want.status && (c[:expected].nil? || want.out == c[:expected].b)
    when :match then text.match?(c[:expected]) && got.status == want.status
    when :not_match then !text.match?(c[:expected]) && got.status == want.status
    when :valid_syntax then text.include?('Syntax OK') && got.status == 0
    when :normal_exit then got.status == want.status || c[:ignore].include?("SIG#{got.status}") || c[:ignore].include?(got.status)
    when :finish then got.status != 'timeout'
    end
  end

  def describe(c, want)
    case c[:kind]
    when :match then "(stdout must match #{c[:expected].inspect})"
    when :not_match then "(stdout must not match #{c[:expected].inspect})"
    when :normal_exit then '(any stdout)'
    when :finish then '(any stdout, must finish)'
    when :equal then "#{want.out}#{"\n(upstream expects #{c[:expected].inspect}, the reference disagrees)" if c[:expected] && c[:expected].b != want.out}"
    end
  end

  # A rewrite the reference runs cleanly and repeatably. One that changes the output is preferred.
  def variant(c, original)
    rng = Variant.rng(@g.opt.seed, c[:id])
    spare = nil
    [[true, true], [false, true], [true, false], [true, false]].each do |ints, strings|
      src = Variant.program(c[:src], rng, ints:, strings:) or next
      a = side(:ref, c, src, timeout: 5.0)
      next unless a.status == 0 && side(:ref, c, src, timeout: 5.0).then { it.out == a.out && it.status == 0 }
      return [src, a] if a.out != original.out
      spare ||= [src, a]
    end
    spare
  end

  def text(c, src)
    head = c[:kw].key?(:frozen_string_literal) ? "#frozen_string_literal:#{c[:kw][:frozen_string_literal]}\n" : ''
    return "#{head}\nprint(begin; #{src}; end)\n" unless @g.opt.rung == 'btest'
    "#{head}\nclass BT_Skip < Exception; end; def skip(msg) = raise(BT_Skip, msg.to_s)\nprint(begin; #{src}; rescue BT_Skip; $!.message; end)\n"
  end

  # The program always has the same name, so its name says nothing about which case it is.
  def side(who, c, src, timeout: nil)
    @g.side(who, ['-W0', *c[:opt].to_s.split, 't.rb'], timeout:) { |dir| File.write("#{dir}/t.rb", text(c, src)) }
  end
end
