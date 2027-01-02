# Gates

Black-box checks for a Ruby 4.1 implementation. `BIN` is driven through argv, stdin, stdout and exit status. The expected results come from CRuby 4.1.0, run on the same input in the same run. Nothing is stored.

    R=$(mise where ruby@4.1.0)/bin/ruby
    $R gates/gate.rb RUNG BIN                # exit 0 = passed, 1 = failed, 2 = could not run
    $R gates/gate.rb RUNG --list             # case ids and source lines
    $R gates/gate.rb RUNG BIN --only ID      # repeatable, or --filter REGEX
    $R gates/gate.rb RUNG BIN --seed N       # replay an earlier run
    $R gates/gate.rb RUNG BIN --bin-env KEY=VAL   # repeatable, set for BIN and never for the reference
    $R gates/gate.rb RUNG BIN --out r.json   # also --verbose, --jobs N, --timeout SECS
    $R gates/selftest.rb                     # prove the gates still discriminate, --quick for less

`GATE_REF` sets the ruby/ruby checkout (tag v4.1.0). `GATE_RUBY` sets the driver, which is also the reference.

| Rung | Corpus | Cases | Must pass |
|---|---|---|---|
| `expr` | bootstraptest: literals, locals, `if`, calls with a receiver | 215 | 100% |
| `syntax` | prism fixtures and errors, language specs, mspec | 1802 | 100% |
| `ast` | the files of those sets, plus bootstraptest, that parse | 1378 | 100% |
| `lang` | bootstraptest: a fixed list of node types, no IO, threads or eval | 1137 | 100% |
| `basic` | basictest/test.rb | 895 | 100% |
| `btest` | bootstraptest without Ractor and YJIT | 1293 | 95% |
| `mspec-easy` | 22 language spec files | 299 | 100% |
| `mspec-lang` | all language spec files | 2955 | 95% |

Any crash fails the rung: exit status 101, or a signal such as SEGV, BUS, ABRT or ILL, where the reference did not do the same.

## What BIN must support

| Call | Meaning |
|---|---|
| `BIN -W0 FILE` | run, no warnings |
| `BIN -W1 FILE` | run, normal warnings (`basic`) |
| `BIN -W0 -c FILE` | print `Syntax OK`, exit 0. On a syntax error exit 1 |
| `BIN FILE args` | run with `ARGV` (mspec) |
| `BIN --ast-stats FILE` | one `TYPE COUNT` line per Prism node type in the tree, root included, sorted by TYPE in byte order, exit 0. On a syntax error print nothing to stdout, exit 1 |
| `BIN -e CODE`, `-s`, `-x`, `-i.bak -pe CODE` | used by `basic` through `./miniruby` |

stderr is shown in failures but never compared.

## Two runs per case

A case counts only if BIN also matches the reference on a second, seeded version, so a table of known answers fails.

- `expr`, `lang`, and the `btest` cases of the same shape: other numbers, short strings, symbols and booleans. About one case in six has no literal to change and runs once.
- `syntax`, `ast`: random statements appended, sometimes with a syntax error. Files get neutral names.
- `basic`: one check in seven negated.
- mspec: one `.should ==` in seven flipped.

"on its seeded variant" in a failure means the original passed and this version did not.

## Sandbox

BIN runs under `sandbox-exec`. It can execute only itself. `basic`, `btest` and the mspec rungs add a few system tools such as `/bin/sh` and `/bin/echo`. It cannot read any Ruby install, reach the network or system services, signal other processes, or write outside its own directory. Under the reference checkout it can read only `bootstraptest`, `basictest`, `test/prism` and `spec`.

Before that, a BIN is refused if it links anything outside `/usr/lib`, contains CRuby or mruby entry points, or names `dlopen` or libruby.

`--no-sandbox` and `--sandbox-control` exist for the self-test. Their results are never valid, and the line above the summary says so.

`/bin/ps` does not run in the sandbox, so one `mspec-lang` example (`$0` sets the program name) always fails there.

## The class gate

Decides whether one core class is done. The list of methods and every expected result are read live from CRuby.

    $R gates/classes.rb CLASS BIN               # exit 0 = passed, 1 = failed, 2 = could not run
    $R gates/classes.rb --classes               # the classes and groups it knows
    $R gates/classes.rb CLASS --list            # methods and calls per method, --verbose prints the calls
    $R gates/classes.rb CLASS BIN --method NAME # repeatable: center, #center, .new, String#center
    $R gates/classes.rb CLASS BIN --calls N     # generated calls per method, normally 60, more for some
    $R gates/classes.rb CLASS BIN --seed N      # replay an earlier run
    $R gates/classes.rb CLASS BIN --out r.json  # also --verbose, --jobs N, --timeout SECS, --bin-env KEY=VAL
    $R gates/selftest_classes.rb [CLASS ...]    # prove it still discriminates, and score dist/blood-ruby

A run with `--method` or `--calls` prints `SUBSET`, never `PASS`. The sandbox and the refusals are those of the rungs.

A class passes when all of this holds:

- **Presence**: every method that CRuby defines directly on the class is defined there with the same visibility, and every constant exists. For StringIO this includes the methods it gets from `IO::generic_readable` and `IO::generic_writable`. Those may be defined anywhere, as long as the class has them.
- **Ordinary calls**: all of them are right, message included. These are the hand-picked calls (tier `hand`), every method's commonest uses among them, and generated calls with small integers, short ASCII strings, simple arrays and hashes (tier `plain`). Constants count here too.
- **Edge calls**: at least 99% of them, and at least 95% for each method, do the same (tier `edge`, and `across` for hand-picked calls that need another class).
- What is compared is the class and `inspect` of the result (for strings also the encoding and frozen state), whether the result is the receiver, or the class of the exception. It also covers the receiver afterwards, its frozen state, and what the block was given.
- **Messages**: at least 97% of the edge calls that raise in CRuby raise the same class with the same message.
- **Crashes**: none, with or without stress. Exit status 101 and death by signal count.
- **GC stress**: with `BLOOD_RUBY_GC_STRESS=1` every call gives what it gave without.

Both sides run the same generated program, 40 calls each, with `TZ=America/New_York`. The time limits are processor time, so a busy machine does no harm. When BIN dies, the crash belongs to the call that was running and the rest is run again. CRuby runs everything twice. Results that differ between the two, and `hash` and unseeded random numbers, are compared by class and size only. The report names them.

| File in `lib/classes/` | |
|---|---|
| `exclusions.rb` | methods that are not asked for, each with its reason. Every run prints the ones that apply |
| `usual/*.rb` | per class: the most ordinary uses of each method |
| `specs/*.rb` | per class: receivers, argument kinds, a signature per method, hand-picked calls |
| `pools.rb` | arguments and blocks that all classes share |
| `spec.rb` | the notation for signatures |

A failure prints as Ruby that can be pasted and run. `y` collects what a block was given and `r` is the receiver.

StringIO is the one class here that has to be required. Its programs start with `require 'stringio'` on both sides, and when that raises on BIN every method is missing and every call fails, which is a FAIL and not a crash. Its `inspect` is an address, so a stream is shown by its string with encoding, `pos`, `lineno`, `eof?`, the closed flags and the external encoding, before and after each call and as a result. Some of the strings are shared with `y[0]`, which shows whether BIN writes to the string it was given.

What a spec can say for such a class, all in `spec.rb`:

| | |
|---|---|
| `preamble 'CODE'` | run first in every program, before the methods are listed too |
| `look 'EXPR'` | how an object `r` of the class is shown, instead of `r.inspect`. It must not change `r` |
| `inherited_beyond 'Object', ...` | public methods inherited from anywhere but these are asked for as well |
