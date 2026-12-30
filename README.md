# Blood Ruby

Ruby 4.1, written in [Blood](https://github.com/anomalyco/blood).

It runs the language itself: methods, blocks, classes, exceptions. Most of the core library is
missing. First goal: match CRuby 4.1.0 on its own bootstrap tests.

```sh
scripts/build.sh                    # needs Blood 0.0.26, leaves dist/blood-ruby
dist/blood-ruby FILE                # run a program
dist/blood-ruby -c FILE             # check the syntax
scripts/check.sh                    # all checks, needs CRuby 4.1.0 as well
```

To add to the core library, read [docs/builtins.md](docs/builtins.md).
