# Where this package comes from

Everything is taken from CRuby at tag `v4.1.0` and rewritten in Blood. Nothing is copied from Blood
itself.

| Files | Derived from | Licence |
|---|---|---|
| `ast` `token` `classparse` `parse` `cclass` | `regparse.c`, `regparse.h`, `regint.h` | `ONIGMO.txt` |
| `names` `measure` `setup` `folds` `optimize` `emit` | `regcomp.c`, `regint.h` | `ONIGMO.txt` |
| `vm` `memo` `search` | `regexec.c`, `regint.h` | `ONIGMO.txt` |
| `enc` `props` | `regenc.c`, `regenc.h`, `enc/unicode.c`, `enc/utf_8.c`, `enc/us_ascii.c`, `enc/ascii.c` | `ONIGMO.txt` |
| `fault` | `regerror.c`, `re.c` | `ONIGMO.txt`, `RUBY.txt` |
| `escape` `regex` | `re.c` | `RUBY.txt` |
| `graphemes` | `string.c` | `RUBY.txt` |
| `ucd/ranges` `ucd/names` `ucd/fold` | `enc/unicode/18.0.0/name2ctype.h`, `casefold.h` | `UNICODE.txt` |
| `ucd/latin1` | `enc/unicode.c` | `ONIGMO.txt` |
| `corpus/harvested.txt` | `test/ruby/test_regexp.rb` | `RUBY.txt` |
| `corpus/harvested.txt` | `spec/ruby/` | `RUBY-SPEC.txt` |

The Onigmo files share one licence text and differ only in years: Kosako from 2002 to between 2006
and 2018, Takata from 2011 to 2011 or 2019 (`enc/unicode.c` and `enc/utf_8.c` name only Kosako).
`ONIGMO.txt` has the widest span. `enc/us_ascii.c` has no header; `LEGAL` lists it with Onigmo. The
two generated Unicode headers have no licence line and `LEGAL` does not mention them. Their data is
from the Unicode Character Database, so they carry the Unicode licence.
