# Blood Ruby

Ruby 4.1, written in [Blood](https://github.com/anomalyco/blood).

It parses Ruby but does not run it yet. First goal: match CRuby 4.1.0 on its own bootstrap tests.

```sh
scripts/build.sh                    # needs Blood 0.0.26, leaves dist/blood-ruby
dist/blood-ruby -c FILE             # check the syntax
scripts/check.sh                    # all checks, needs CRuby 4.1.0 as well
```

- `syntax/`: the syntax tree and its loader
- `prism/`: CRuby's parser, in C, behind the `ruby.syntax.Parser` service
- `vm/`: the interpreter, empty for now
- `cli/`: the program
- `tools/`: generators, run by hand
