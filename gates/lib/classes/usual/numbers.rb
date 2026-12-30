ROUNDED = <<~'C'
  floor ceil round truncate;; 2.5.NAME;; -2.5.NAME;; 3.14159.NAME(2);; 1234.5.NAME(-2);; 7.0.NAME
C

ClassSpec.find('Integer').usual <<~'C'
  .sqrt;; Integer.sqrt(16);; Integer.sqrt(24);; Integer.sqrt(0);; Integer.sqrt(1000000)
  .try_convert;; Integer.try_convert(5);; Integer.try_convert("5");; Integer.try_convert(nil);; Integer.try_convert(2.5)
  +;; 1 + 2;; 2 + 2;; 5 + -7;; 1 + 2.5;; 1000000 * 1000000 + 1;; 0 + 0;; 1 + "a";; 1 + nil
  -;; 5 - 3;; 3 - 5;; 5 - 2.5;; 0 - 1;; 10 - 10
  *;; 2 * 3;; -4 * 5;; 2 * 1.5;; 0 * 7;; 99999 * 99999
  /;; 7 / 2;; -7 / 2;; 6 / 3;; 7 / 2.0;; 1 / 0;; 0 / 5
  div;; 7.div(2);; -7.div(2);; 7.div(2.5);; 7.div(0)
  % modulo;; 7.NAME(3);; -7.NAME(3);; 7.NAME(-3);; 6.NAME(3);; 7.NAME(2.5);; 7.NAME(0);; 10.NAME(2)
  remainder;; 7.remainder(3);; -7.remainder(3);; 7.remainder(-3);; 7.remainder(2.5)
  divmod;; 7.divmod(3);; -7.divmod(3);; 7.divmod(2.5);; 7.divmod(0)
  **;; 2 ** 10;; 2 ** 0;; 2 ** -1;; 2 ** 0.5;; 10 ** 3;; -2 ** 2;; 2 ** 100
  pow;; 2.pow(10);; 2.pow(10, 1000);; 3.pow(2);; 2.pow(-1)
  fdiv;; 7.fdiv(2);; 1.fdiv(3);; 1.fdiv(0);; 6.fdiv(3)
  ceildiv;; 7.ceildiv(2);; 6.ceildiv(2);; -7.ceildiv(2)
  < <= > >=;; 1.NAME(2);; 2.NAME(1);; 2.NAME(2);; 1.NAME(1.5);; 1.NAME("a");; 1.NAME(nil)
  <=>;; 1 <=> 2;; 2 <=> 1;; 1 <=> 1;; 1 <=> 1.5;; 1 <=> "a"
  == ===;; 1.NAME(1);; 1.NAME(2);; 1.NAME(1.0);; 1.NAME("1");; 1.NAME(nil)
  & | ^;; 6.NAME(3);; 12.NAME(10);; 0.NAME(5);; -1.NAME(255);; 6.NAME(1.5)
  <<;; 1 << 3;; 5 << 0;; 8 << -2;; 1 << 70
  >>;; 8 >> 2;; 5 >> 0;; 1 >> -3;; -8 >> 1
  ~;; ~5;; ~0;; ~-1
  -@;; -(5);; r = 5; -r;; r = -5; -r;; r = 0; -r
  [];; 5[0];; 5[1];; 10[0, 2];; 5[70]
  abs magnitude;; 5.NAME;; -5.NAME;; 0.NAME
  allbits? anybits? nobits?;; 6.NAME(2);; 6.NAME(3);; 6.NAME(1);; 0.NAME(1)
  bit_count;; 5.NAME;; 0.NAME;; 255.NAME
  bit_length;; 5.NAME;; 0.NAME;; 255.NAME;; 256.NAME
  ceil floor truncate;; 15.NAME;; 15.NAME(-1);; 15.NAME(1);; -15.NAME(-1);; 1234.NAME(-2)
  round;; 15.round;; 15.round(-1);; 14.round(-1);; 1234.round(-2);; 25.round(-1, half: :even)
  chr;; 65.chr;; 97.chr;; 10.chr;; 233.chr("UTF-8");; 300.chr
  coerce;; 1.coerce(2);; 1.coerce(2.5);; 1.coerce("3")
  denominator numerator;; 5.NAME;; 0.NAME;; -3.NAME
  digits;; 123.digits;; 0.digits;; 255.digits(16)
  downto;; 3.downto(1) { |x| y << x };; 3.downto(1).to_a;; 1.downto(3).to_a
  upto;; 1.upto(3) { |x| y << x };; 1.upto(3).to_a;; 3.upto(1).to_a
  times;; 3.times { |x| y << x };; 3.times.to_a;; 0.times { |x| y << x };; 3.times.map { |x| x * 2 }
  even? odd? zero?;; 2.NAME;; 3.NAME;; 0.NAME;; -1.NAME
  integer?;; 5.NAME;; 0.NAME;; -1.NAME
  gcd lcm gcdlcm;; 12.NAME(18);; 7.NAME(5);; 6.NAME(0);; -12.NAME(18)
  inspect to_s;; 5.NAME;; -42.NAME;; 255.NAME(16);; 5.NAME(2);; 0.NAME
  next succ pred;; 1.NAME;; -1.NAME;; 0.NAME;; 99.NAME
  ord to_i to_int;; 5.NAME;; -5.NAME;; 0.NAME
  rationalize to_r;; 5.NAME;; -5.NAME;; 0.NAME
  size;; 1.size;; 100.size;; (2**70).size
  to_f;; 5.to_f;; -3.to_f;; 0.to_f
C

ClassSpec.find('Float').usual <<~'C'
  +;; 1.5 + 2.5;; 1.5 + 1;; 0.1 + 0.2;; 1.5 + "a"
  -;; 2.5 - 1.5;; 2.5 - 1;; 0.3 - 0.1
  *;; 1.5 * 2;; 2.5 * 2.5;; 1.1 * 3
  / quo fdiv;; 5.0.NAME(2);; 1.0.NAME(3);; 1.0.NAME(0);; 7.5.NAME(2.5)
  % modulo;; 7.5.NAME(2);; -7.5.NAME(2);; 5.0.NAME(5);; 5.5.NAME(1.5)
  **;; 2.0 ** 3;; 2.0 ** 0.5;; 2.5 ** 2;; 4.0 ** -1
  divmod;; 7.5.divmod(2);; -7.5.divmod(2);; 6.0.divmod(3)
  < <= > >=;; 1.5.NAME(2);; 2.5.NAME(1);; 2.0.NAME(2);; 1.5.NAME(1.5);; 1.5.NAME("a")
  <=>;; 1.5 <=> 2;; 2.5 <=> 1.5;; 1.0 <=> 1;; 1.5 <=> "a"
  == ===;; 1.0.NAME(1);; 1.5.NAME(1.5);; 1.5.NAME(2);; 1.0.NAME("1")
  eql?;; 1.0.eql?(1.0);; 1.0.eql?(1);; 1.5.eql?(2.5)
  -@;; r = 1.5; -r;; r = -1.5; -r;; r = 0.0; -r
  abs magnitude;; 1.5.NAME;; -1.5.NAME;; 0.0.NAME
  angle arg phase;; 1.5.NAME;; -1.5.NAME;; 0.0.NAME
  coerce;; 1.5.coerce(2);; 1.5.coerce(2.5);; 1.5.coerce("3")
  numerator denominator;; 0.5.NAME;; 1.5.NAME;; 2.0.NAME
  finite? infinite? nan?;; 1.5.NAME;; (1.0 / 0).NAME;; (0.0 / 0).NAME;; (-1.0 / 0).NAME
  hash;; 1.5.hash == 1.5.hash;; 1.5.hash == 2.5.hash;; {1.5 => 2}[1.5]
  inspect to_s;; 1.5.NAME;; 1.0.NAME;; 100.0.NAME;; 0.1.NAME;; -2.25.NAME;; 1e20.NAME;; 3.14159.NAME;; 1234567.89.NAME
  negative? positive? zero?;; 1.5.NAME;; -1.5.NAME;; 0.0.NAME
  next_float prev_float;; 1.0.NAME;; 0.5.NAME;; 100.0.NAME
  rationalize to_r;; 0.5.NAME;; 1.5.NAME;; 2.0.NAME;; 0.3.NAME
  to_f;; 1.5.NAME;; 0.0.NAME;; -2.5.NAME
  to_i to_int;; 1.5.NAME;; -1.5.NAME;; 2.0.NAME;; 99.99.NAME
C
ClassSpec.find('Float').usual ROUNDED

ClassSpec.find('Rational').usual <<~'C'
  + - *;; 1/2r.NAME(1/3r);; (1/2r).NAME(1);; (1/2r).NAME(0.5);; (3/4r).NAME(1/4r)
  / quo;; (1/2r).NAME(1/3r);; (1/2r).NAME(2);; (1/2r).NAME(0.5);; (1/2r).NAME(0)
  **;; (1/2r) ** 2;; (1/2r) ** -1;; (2/3r) ** 3;; (1/4r) ** 0.5
  <=>;; (1/2r) <=> (1/3r);; (1/2r) <=> 1;; (1/2r) <=> 0.5;; (1/2r) <=> "a"
  ==;; (1/2r) == (2/4r);; (1/2r) == 0.5;; (2/1r) == 2;; (1/2r) == "a"
  -@;; r = (1/2r); -r;; r = (-1/2r); -r;; r = 0r; -r
  abs magnitude;; (1/2r).NAME;; (-1/2r).NAME;; 0r.NAME
  ceil floor round truncate;; (7/2r).NAME;; (-7/2r).NAME;; (22/7r).NAME(2);; (1/3r).NAME
  coerce;; (1/2r).coerce(1);; (1/2r).coerce(0.5);; (1/2r).coerce(1/3r)
  numerator denominator;; (1/2r).NAME;; (6/4r).NAME;; 3r.NAME
  fdiv;; (1/2r).fdiv(2);; (1/3r).fdiv(1);; (3/2r).fdiv(0.5)
  hash;; (1/2r).hash == (1/2r).hash;; (1/2r).hash == (1/3r).hash;; {(1/2r) => 1}[(1/2r)]
  inspect to_s;; (1/2r).NAME;; (-3/4r).NAME;; 3r.NAME
  negative? positive?;; (1/2r).NAME;; (-1/2r).NAME;; 0r.NAME
  rationalize;; (1/2r).rationalize;; (3333/10000r).rationalize(1/100r);; (1/3r).rationalize(1/10r)
  to_f;; (1/2r).to_f;; (1/3r).to_f;; 3r.to_f
  to_i;; (7/2r).to_i;; (-7/2r).to_i;; (1/2r).to_i
  to_r;; (1/2r).to_r;; 3r.to_r;; (-1/2r).to_r
  marshal_dump;; (1/2r).send(:marshal_dump);; 3r.send(:marshal_dump);; (-1/2r).send(:marshal_dump)
C

ClassSpec.find('Complex').usual <<~'C'
  .rect .rectangular;; Complex.NAME(1, 2);; Complex.NAME(3);; Complex.NAME(1.5, -2);; Complex.NAME("a")
  .polar;; Complex.polar(1, 0);; Complex.polar(2);; Complex.polar(1, 2).abs
  + - *;; (1+2i).NAME(3+4i);; (1+2i).NAME(2);; (1+2i).NAME(1.5)
  / quo;; (1+2i).NAME(3+4i);; (4+2i).NAME(2);; (1+2i).NAME(0.5)
  **;; (1+2i) ** 2;; (1+2i) ** 0;; (1+2i) ** -1;; 1i ** 2
  fdiv;; (1+2i).fdiv(2);; (3+6i).fdiv(3);; (1+2i).fdiv(4)
  ==;; (1+2i) == (1+2i);; (1+2i) == (2+1i);; Complex(1, 0) == 1;; (1+2i) == "a"
  <=>;; Complex(1, 0) <=> 2;; (1+2i) <=> 1;; Complex(3, 0) <=> Complex(2, 0)
  eql?;; (1+2i).eql?(1+2i);; (1+2i).eql?(1.0+2i);; (1+2i).eql?(1)
  -@;; r = (1+2i); -r;; r = 1i; -r;; r = (-1-2i); -r
  abs magnitude abs2;; (3+4i).NAME;; 1i.NAME;; (1+1i).NAME
  angle arg phase;; 1i.NAME;; (1+1i).NAME;; Complex(-1, 0).NAME
  coerce;; (1+2i).coerce(3);; (1+2i).coerce(3+4i);; (1+2i).coerce("a")
  conj conjugate;; (1+2i).NAME;; (1-2i).NAME;; 1i.NAME
  numerator denominator;; (1+2i).NAME;; Complex(1/2r, 1/3r).NAME;; 1i.NAME
  finite? infinite? real?;; (1+2i).NAME;; Complex(1, 0).NAME;; Complex(1.0 / 0, 1).NAME
  hash;; (1+2i).hash == (1+2i).hash;; (1+2i).hash == (2+1i).hash;; {(1+2i) => 1}[1+2i]
  real imag imaginary;; (1+2i).NAME;; (1.5-2i).NAME;; 3i.NAME
  inspect to_s;; (1+2i).NAME;; (1-2i).NAME;; (1.5+0.5i).NAME;; 1i.NAME
  polar rect rectangular;; (3+4i).NAME;; 1i.NAME;; Complex(2, 0).NAME
  rationalize to_r;; Complex(1, 0).NAME;; Complex(0.5, 0).NAME;; (1+2i).NAME
  to_c;; (1+2i).to_c;; 1i.to_c;; Complex(1, 0).to_c
  to_f to_i;; Complex(3, 0).NAME;; Complex(2.5, 0).NAME;; (1+2i).NAME
  marshal_dump;; (1+2i).send(:marshal_dump);; 1i.send(:marshal_dump);; (1.5+2i).send(:marshal_dump)
C

ClassSpec.find('Numeric').usual <<~'C'
  %;; Num.new(7) % 3;; Num.new(7) % Num.new(2);; Num.new(6) % 3
  +@;; +5;; r = 5; +r;; r = -1.5; +r;; r = Num.new(2); +r
  -@;; r = Bare.new; -r;; r = Num.new(2); -r;; r = Num.new(-2); -r
  <=>;; r = Bare.new; r <=> r;; Bare.new <=> 1;; Bare.new <=> Bare.new
  abs magnitude;; Num.new(5).NAME;; Num.new(-5).NAME;; Num.new(0).NAME
  abs2;; 3.abs2;; -3.abs2;; 1.5.abs2;; Num.new(3).abs2
  angle arg phase;; 3.NAME;; -3.NAME;; Num.new(3).NAME;; Num.new(-3).NAME
  ceil floor round truncate;; Num.new(2.5).NAME;; Num.new(-2.5).NAME;; Num.new(3).NAME
  clone dup;; 5.NAME;; 1.5.NAME;; Num.new(5).NAME
  coerce;; Num.new(1).coerce(2);; 1.coerce(2.5);; Bare.new.coerce("a")
  conj conjugate real;; 5.NAME;; 1.5.NAME;; Num.new(5).NAME
  i;; 5.i;; 1.5.i;; -2.i
  imag imaginary;; 5.NAME;; 1.5.NAME;; Num.new(5).NAME
  div;; Num.new(7).div(2);; 7.5.div(2);; (7/2r).div(1);; 7.5.div(0)
  divmod;; Num.new(7).divmod(2);; Num.new(-7).divmod(2);; Num.new(6).divmod(3)
  eql?;; Num.new(1).eql?(Num.new(1));; Num.new(1).eql?(1);; Num.new(1).eql?(Num.new(2))
  fdiv quo;; Num.new(7).NAME(2);; Num.new(6).NAME(3);; 7.NAME(2)
  finite? infinite?;; 5.NAME;; Num.new(5).NAME;; (1/2r).NAME
  integer? real?;; 5.NAME;; Num.new(5).NAME;; 1.5.NAME
  modulo;; Num.new(7).modulo(3);; Num.new(-7).modulo(3);; Num.new(6).modulo(3)
  remainder;; Num.new(7).remainder(3);; Num.new(-7).remainder(3);; 7.5.remainder(2);; -7.5.remainder(2)
  negative? positive? zero? nonzero?;; 5.NAME;; -5.NAME;; 0.NAME;; Num.new(5).NAME;; Num.new(-5).NAME;; Num.new(0).NAME
  numerator denominator;; Num.new(5).NAME;; Num.new(0.5).NAME;; Num.new(-3).NAME
  polar rect rectangular;; 5.NAME;; -5.NAME;; 1.5.NAME;; Num.new(5).NAME
  step;; 1.step(5) { |x| y << x };; 1.step(10, 3).to_a;; 10.step(1, -4).to_a;; 1.0.step(2.0, 0.5).to_a;; 1.step(by: 2, to: 7).to_a;; 1.step(10, 3).size
  to_c;; 5.to_c;; 1.5.to_c;; Num.new(5).to_c
  to_int;; Num.new(5).to_int;; Num.new(2.5).to_int;; Num.new(-2.5).to_int
  singleton_method_added;; r = Num.new(1); def r.foo; 1; end;; r = Num.new(1); r.send(:singleton_method_added, :foo);; r = Bare.new; def r.bar; 2; end
C

ClassSpec.find('Comparable').usual <<~'C'
  < <= > >= ==;; Cmp.new(1).NAME(Cmp.new(2));; Cmp.new(2).NAME(Cmp.new(1));; Cmp.new(1).NAME(Cmp.new(1));; Cmp.new(1).NAME(2);; "a".NAME("b")
  between?;; Cmp.new(2).between?(Cmp.new(1), Cmp.new(3));; Cmp.new(5).between?(Cmp.new(1), Cmp.new(3));; 5.between?(1, 10);; "b".between?("a", "c");; 5.between?(5, 5)
  clamp;; 5.clamp(1, 3);; 0.clamp(1, 3);; 2.clamp(1, 3);; 5.clamp(1..3);; 0.clamp(1..);; Cmp.new(5).clamp(Cmp.new(1), Cmp.new(3));; "z".clamp("a", "c")
C

ClassSpec.find('NilTrueFalse').usual <<~'C'
  &;; nil & true;; true & 1;; true & nil;; true & false;; false & true;; false & nil
  |;; nil | true;; nil | nil;; true | false;; true | nil;; false | 1;; false | false
  ^;; nil ^ true;; true ^ true;; true ^ nil;; false ^ true;; false ^ false
  == ===;; nil.NAME(nil);; nil.NAME(false);; true.NAME(true);; true.NAME(1);; false.NAME(false);; false.NAME(nil)
  =~;; nil =~ /a/;; nil =~ nil;; nil =~ "a"
  inspect to_s;; nil.NAME;; true.NAME;; false.NAME;; "#{nil}#{true}"
  nil?;; nil.nil?;; 5.nil?;; false.nil?
  to_a to_h to_i to_f to_c to_r rationalize;; nil.NAME;; nil.NAME.class
C

ClassSpec.find('Math').usual <<~'C'
  .sqrt .cbrt;; Math.NAME(4);; Math.NAME(9);; Math.NAME(2);; Math.NAME(0);; Math.NAME(1.44);; Math.NAME(27);; Math.NAME(100)
  .sin .cos .tan .atan;; Math.NAME(0);; Math.NAME(1);; Math.NAME(Math::PI);; Math.NAME(Math::PI / 2);; Math.NAME(-0.5);; Math.NAME("a")
  .sinh .cosh .tanh .asinh;; Math.NAME(0);; Math.NAME(1);; Math.NAME(-1);; Math.NAME(2.5)
  .asin .acos .atanh;; Math.NAME(0);; Math.NAME(0.5);; Math.NAME(-0.5);; Math.NAME(1);; Math.NAME(2)
  .acosh;; Math.NAME(1);; Math.NAME(2);; Math.NAME(10);; Math.NAME(0)
  .atan2;; Math.NAME(1, 1);; Math.NAME(1, 0);; Math.NAME(-1, -1);; Math.NAME(0, 1);; Math.NAME(3, 4)
  .hypot;; Math.NAME(3, 4);; Math.NAME(1, 1);; Math.NAME(0, 5);; Math.NAME(5.0, 12.0)
  .exp .expm1;; Math.NAME(0);; Math.NAME(1);; Math.NAME(-1);; Math.NAME(2.5)
  .log;; Math.log(1);; Math.log(10);; Math.log(Math::E);; Math.log(8, 2);; Math.log(100, 10);; Math.log(0.5);; Math.log(-1)
  .log2 .log10 .log1p;; Math.NAME(1);; Math.NAME(8);; Math.NAME(100);; Math.NAME(1000);; Math.NAME(0.5)
  .erf .erfc;; Math.NAME(0);; Math.NAME(1);; Math.NAME(-1);; Math.NAME(0.5)
  .gamma .lgamma;; Math.NAME(1);; Math.NAME(5);; Math.NAME(0.5);; Math.NAME(10);; Math.NAME(2.5)
  .frexp;; Math.NAME(8);; Math.NAME(0.5);; Math.NAME(0);; Math.NAME(1234)
  .ldexp;; Math.NAME(0.5, 4);; Math.NAME(1, 3);; Math.NAME(0.75, 2)
C

ClassSpec.find('Random').usual <<~'C'
  .new_seed;; Random.new_seed.class;; Random.new_seed > 0
  .seed;; Random.seed.class;; Random.srand(3); Random.seed
  .srand;; Random.srand(3); Random.srand(4);; Random.srand(3); [Random.rand(100), Random.rand(100)]
  .rand;; Random.rand.between?(0, 1);; Random.rand(10).between?(0, 9);; Random.rand(1..6).between?(1, 6);; Random.srand(3); Random.rand(100)
  .random_number;; Random.random_number(10).between?(0, 9);; Random.random_number.between?(0, 1)
  .bytes .urandom;; Random.NAME(4).size;; Random.NAME(0);; Random.NAME(8).encoding
  ==;; Random.new(1) == Random.new(1);; Random.new(1) == Random.new(2);; Random.new(1) == 1
  rand;; Random.new(42).rand;; Random.new(42).rand(100);; Random.new(42).rand(1..6);; Random.new(1).rand(1.5);; r = Random.new(7); [r.rand(10), r.rand(10), r.rand(10)];; Random.new(1).rand(0)
  random_number;; Random.new(42).random_number;; Random.new(42).random_number(100);; Random.new(42).random_number(1..6)
  bytes;; Random.new(42).bytes(4);; Random.new(42).bytes(0);; Random.new(1).bytes(10)
  seed;; Random.new(42).seed;; Random.new(0).seed;; Random.new.seed.class
  initialize;; Random.new(42).rand(100);; Random.new(3).seed;; Random.new.rand.class
  initialize_copy;; r = Random.new(1); r.rand; r.dup.rand == r.rand;; r = Random.new(1); r.clone == r
C
