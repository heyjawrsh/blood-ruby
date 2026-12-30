ClassSpec.define 'Math' do
  helper 'MathHost', 'class MathHost; include Math; def inspect; "MathHost"; end; end'
  host 'MathHost.new'
  recv 'MathHost.new'
  # most arguments inside the domain of the function, the rest at and beyond its edges
  kind('x') do
    case rng.rand
    when 0..0.4 then k_float
    when 0.4..0.6 then (rng.rand * 2 - 1).round(rng.rand(1..12)).then { it.negative? ? "(#{it})" : it.to_s }
    when 0.6..0.75 then k_int
    when 0.75..0.85 then k_rat
    when 0.85..0.93 then pick(%w[ToF.new(0.5) ToF.new(2.0) ToF.new(-1.0)])
    else pick(['nil', '"1"', ':a', '1i', 'Complex(1, 0)', 'ToInt.new(1)', 'ToF.new("x")', 'ToF.new(nil)', '[1]', 'true']) end
  end
  kind('unit') { chance(0.75) ? pick(['0.5', '1', '-1', '1.0', '-1.0', '0', '-0.0', '1/2r', '1.0000000001', (rng.rand * 2 - 1).round(rng.rand(1..15)).then { it.negative? ? "(#{it})" : it }]) : value('x') }
  kind('pos') { chance(0.75) ? pick([(rng.rand * 10**rng.rand(-3..12)).to_s, k_small.delete('-'), '10**400', '2**1024', '10**20', '1e-320', '3r', '(1/7r)', '2**(2**10)', '8']) : value('x') }
  kind('base') { chance(0.75) ? pick(%w[2 10 0.5 2.5 1 0 -1 3r 10**30 Float::INFINITY 0.0 -0.0 Math::E]) : value('x') }
  kind('exp') { chance(0.8) ? rng.rand(-1100..1100).to_s : pick(%w[0 1.9 2**31 2**64 -2**64 nil "1" ToInt.new(3) 2r 1e3]) }
  kind('gam') { chance(0.7) ? pick([rng.rand(-3..175).to_s, rng.rand(-3..25).to_s, (rng.rand * 30 - 5).to_s, '0.5', '171.5', '-0.5', '0.0', '-0.0', '-1', '23', '24', '1.0', '2.0']) : value('x') }

  sigs <<~S
    .acos .asin .atanh: unit
    .atan .cos .sin .tan .cosh .sinh .tanh .asinh .exp .expm1 .cbrt .erf .erfc: x
    .atan2 .hypot: x x
    .sqrt .log10 .log2 .log1p .acosh: pos
    .log: pos | pos base
    .frexp: x
    .ldexp: x exp
    .gamma .lgamma: gam
  S

  hand '.sqrt', <<~C
    Math.sqrt(4)
    Math.sqrt(2**64)
    Math.sqrt(10**40)
    Math.sqrt(-0.0)
    Math.sqrt(-1)
  C
  hand '.log', <<~C
    Math.log(2**1000)
    Math.log(8, 2)
    Math.log(2**1000, 2)
    Math.log(0)
    Math.log(-0.0)
    Math.log(1, "2")
    Math.log
    Math.log(1, 2, 3)
  C
  hand '.cbrt', <<~'C'
    Math.cbrt(27)
    Math.cbrt(-27)
    Math.cbrt(2**90)
  C
  hand '.gamma', <<~'C'
    Math.gamma(171)
    Math.gamma(172)
    Math.gamma(-1)
    Math.gamma(-Float::INFINITY)
  C
  hand '.lgamma', <<~'C'
    Math.lgamma(-1)
    Math.lgamma(0.0)
    Math.lgamma(-0.0)
    Math.lgamma(-Float::INFINITY)
  C
end
