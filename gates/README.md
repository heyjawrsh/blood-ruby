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
| `mspec-lang` | all language spec files | 2955 | 90% |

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
