# Seeded rewrites. A case passes only if BIN also matches the reference on a rewritten copy that no
# answer table can contain, because the seed is picked when the gate runs.
module Variant
  P = Ruby::Prism
  LETTERS = [*'a'..'z'].freeze

  module_function

  # one generator per case, so a subset run sees the same variant as a full run
  def rng(seed, id) = Random.new(Zlib.crc32("#{seed}:#{id}"))

  def each_node(node, &blk)
    yield node
    node.compact_child_nodes.each { each_node(it, &blk) }
  end

  # Same program shape with other literals of the given kinds, or nil when there are none.
  # Every new literal has the same node type as the old one, so a variant needs nothing new from the parser.
  def program(src, rng, kinds)
    r = P.parse(src)
    return unless r.success?
    spots = []
    each_node(r.value) { |n| (kind, loc = literal(n)) && kinds.include?(kind) && spots << [kind, loc] }
    spots.uniq! { |_, loc| loc.start_offset } # 1i is an imaginary node around an integer node
    return if spots.empty?
    picked = spots.select { |kind, _| kind == :word || rng.rand(2).zero? }
    picked = [spots.sample(random: rng)] if picked.empty?
    names = Hash.new { |h, k| h[k] = Array.new(k.size) { LETTERS.sample(random: rng) }.join }
    out = src.b
    picked.sort_by { |_, loc| -loc.start_offset }.each do |kind, loc|
      old = loc.slice
      out[loc.start_offset...loc.end_offset] = case kind
                                               when :word then names[old] # the same word changes the same way everywhere
                                               when :flag then old == 'true' ? 'false' : 'true'
                                               else number(old, rng) end
    end
    out.force_encoding(src.encoding)
  end

  def literal(n)
    case n
    when P::IntegerNode, P::FloatNode, P::RationalNode, P::ImaginaryNode then [:number, n.location] if n.slice.match?(/\A(?:0|[1-9]\d*)(?:\.\d+)?r?i?\z/)
    when P::StringNode then [:word, n.content_loc] if n.content_loc.slice.match?(/\A[a-z]{1,8}\z/)
    when P::SymbolNode then [:word, n.value_loc] if n.value_loc&.slice&.match?(/\A[a-z]{1,8}\z/)
    when P::TrueNode, P::FalseNode then [:flag, n.location]
    end
  end

  # small integers move by up to 3, anything longer gets another last digit
  def number(old, rng)
    return (old.to_i + rng.rand(1..3)).to_s if old.match?(/\A\d{1,2}\z/)
    old.sub(/\d(?=\D*\z)/) { ((it.to_i + rng.rand(1..7)) % 9 + 1).to_s }
  end

  VALID = ['foo.bar(%d, :a, "b")', 'x = [%d, nil, 2.5]', 'def m(a, b = %d, *c, k: 1, **o, &blk) = a', 'if a then b else %d end',
           'case x; in {a: Integer => n, b: [%d, *]} then n; end', '->(q) { q + %d }', 'begin; raise "x"; rescue A, B => e; %d; ensure; z; end',
           'h = {a: 1, "b" => %d, **o}', 'w ||= %d.i', 'class K%d < L; @@v = 1; end', '"a#{b}c" \'%d\'', 'a, (b, *c) = d, %d',
           'while y; break %d; end', 'x&.y += %d', '/r#{e}%d/mi =~ s', 'alias zz%d yy', '%%w[a b %d]', '$g = %d..'].freeze
  BROKEN = ['def (', 'foo(1,', 'end', '1 +* 2', '[1, 2', 'class foo; end', 'x = = 1', 'if true', '"abc', 'case 1; in', 'x = {a: ]', '@1 = 2'].freeze

  # The file with random statements appended, at times ending in a syntax error.
  def file(text, rng, broken:)
    lines = Array.new(rng.rand(1..12)) { format(VALID.sample(random: rng), rng.rand(100)) }
    lines << BROKEN.sample(random: rng) if rng.rand < broken
    text.b + "\n" + lines.join("\n") + "\n"
  end
end
