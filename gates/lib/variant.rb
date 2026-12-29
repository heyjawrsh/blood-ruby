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

  # Same program shape with other small integers and other plain lowercase strings, or nil.
  def program(src, rng, ints:, strings:)
    r = P.parse(src)
    return unless r.success?
    spots = { int: [], str: [] }
    each_node(r.value) do |n|
      case n
      when P::IntegerNode then spots[:int] << n.location if n.slice.match?(/\A\d{1,2}\z/)
      when P::StringNode then spots[:str] << n.content_loc if n.content_loc.slice.match?(/\A[a-z]{1,8}\z/)
      end
    end
    edits = {}
    if ints && !(all = spots[:int]).empty?
      picked = all.select { rng.rand(2).zero? }
      picked = [all.sample(random: rng)] if picked.empty?
      picked.each { edits[it] = (it.slice.to_i + rng.rand(1..3)).to_s }
    end
    if strings
      names = Hash.new { |h, k| h[k] = Array.new(k.size) { LETTERS.sample(random: rng) }.join }
      spots[:str].each { edits[it] = names[it.slice] }
    end
    return if edits.empty?
    out = src.b
    edits.sort_by { |loc, _| -loc.start_offset }.each { |loc, text| out[loc.start_offset...loc.end_offset] = text }
    out.force_encoding(src.encoding)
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
