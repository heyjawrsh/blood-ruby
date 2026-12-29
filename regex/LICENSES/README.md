# Where this package comes from

Everything is taken from CRuby at tag `v4.1.0` and rewritten in Blood. No code comes from Blood's
own `pkg/regex`.

| Files | Derived from | Licence |
|---|---|---|
| `ast` `token` `classparse` `parse` `cclass` | `regparse.c`, `regparse.h` | `ONIGMO.txt` |
| `names` `measure` `setup` `folds` `optimize` `emit` | `regcomp.c` | `ONIGMO.txt` |
| `vm` `memo` `search` | `regexec.c` | `ONIGMO.txt` |
| `enc` `props` | `regenc.c`, `enc/unicode.c`, `enc/utf_8.c` | `ONIGMO.txt` |
| `escape`, `regex`, and the message code in `fault` | `re.c`, `regerror.c` | `RUBY.txt`, `ONIGMO.txt` |
| `ucd/` | `enc/unicode/18.0.0/*.h`, by `tools/gen_ucd.rb` | `UNICODE.txt` |
| `corpus/harvested.txt` | `test/ruby/test_regexp.rb`, `spec/ruby/` | `RUBY.txt`, `RUBY-SPEC.txt` |
