# Blood Ruby

Ruby 4.1, written in [Blood](https://github.com/anomalyco/blood).

It runs the language, fibers, threads, files, processes and signals, and passes CRuby 4.1.0's
`bootstraptest` and `basictest`, the Ractor and YJIT files aside. Of 26 core classes, 25 pass their gate
against CRuby. All 103 encodings and the conversions between them are there. `StringIO` is not finished,
and `TracePoint` and the other libraries written in C are missing. The parser is Prism, CRuby's own, in C.

```sh
scripts/build.sh                    # needs Blood 0.0.30, leaves dist/blood-ruby
dist/blood-ruby FILE                # run a program
dist/blood-ruby -c FILE             # check the syntax
scripts/check.sh                    # all checks, needs CRuby 4.1.0 as well
```

To add to the core library, read [docs/builtins.md](docs/builtins.md).
