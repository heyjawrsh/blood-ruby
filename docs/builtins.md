# Writing core classes

For authors of `vm/core/*.blood`. You need no knowledge of the interpreter beyond this page. The
example to copy from is `vm/core/array.blood`, with its tests in `cli/array_tests.blood`. For a class
that keeps Blood data in its objects, see `vm/core/random.blood`.

CRuby 4.1.0 decides what is right. Run it and look, for error messages too: many changed in 4.1.

**You write in two files: `vm/core/<class>.blood` and `cli/<class>_tests.blood`.** Both exist already for
every class, and the class file is entered everywhere it has to be. When you need something that is not
there, or something in another file is wrong, **stop on that point and report the exact line you need**:
the file, the signature, and why. Never edit a shared file. Go on with the methods that do not need it.

## The one decision: Blood or Ruby

Every method of a core class is written in one of two ways.

- **A native** is a branch of a `match` in Blood. Use it for work on the data itself.
- **A prelude method** is Ruby code in a string constant of the class file. It is compiled when the
  program starts. Use it for **every method that runs a block**, and for methods that are mostly
  calls to other methods.

The rule behind this: *a native never runs a block*. A native that calls a block nests one
interpreter loop inside another, on the native stack. Deep recursion through it would crash, and a
fiber could not switch away inside it. The prelude has neither problem, because Ruby that calls Ruby
does not use the native stack.

Natives may call a Ruby method in the few places where there is no way around it: conversions
(`to_str`), `==`, `eql?`, `hash`, `<=>`, `inspect` and `to_s` of elements. Those calls are counted,
and raise `SystemStackError` when they nest too deep.

## A class file

`vm/core/array.blood`, from top to bottom:

```blood
/// `Array`: ...
namespace ruby.vm

@derive(Copy)
pub enum ArrayFn { Aref, Push, Reverse, ... }          // 1. every native of the file

pub fn ArrayFn.define(mut vm: Vm) {                     // 2. their Ruby names
    let c = Cls.ARRAY
    vm.def(c, "push", .Array(.Push), 0, NONE)
    vm.def(c, "append", .Array(.Push), 0, NONE)
    vm.def_primitive("array_length", .Array(.Length))
}

pub const ARRAY_RUBY: str = r##"                        // 3. the prelude part
class Array
  def each
    ...
"##

pub fn ArrayFn.run(f: ArrayFn, mut vm: Vm, args: Args) -> Val needs { Host } fails { Unwind } {
    let me = vm.recv(args)                              // 4. what they do
    match f {
        .Push => { ... },
    }
}
                                                        // 5. `priv fn` helpers
```

A class that nobody has started yet has a file with one native, `Todo`, which only keeps the place. Put
your first native there instead. An empty `ARRAY_RUBY` is fine too.

`Cls.ARRAY` and the like are in `vm/ids.blood`, with every class and exception of the core, nested ones
such as `Cls.PROCESS_STATUS` and `Cls.LAZY` too. A class that only the prelude uses needs no number,
`class Foo` is enough.

Where things are when the name does not say it:

| | |
|---|---|
| `kernel.blood` | `raise`, `catch`, `loop`, `proc`, `caller`, `tap` |
| `kernel_convert.blood` | `Integer()`, `Float()`, `String()`, `Array()`, `Hash()`, `format` |
| `kernel_output.blood` | `puts`, `p`, `print`, `pp`, `warn`, and the module `Warning` |
| `process.blood` | `Process`, `exit`, `abort`, `at_exit`, `sleep`, `spawn`, `system`, backquotes, `fork`, `IO.popen` |
| `signal.blood` | `Signal`, `trap` |
| `thread.blood`, `fiber.blood`, `ractor.blood` | `Thread`, `Mutex`, `Queue`, `ConditionVariable`; `Fiber`; `Ractor` |
| `load.blood` | `require`, `load`, `autoload`, `__dir__`, `trace_var` |
| `file.blood`, `dir.blood`, `argf.blood` | `File`, `File::Stat`, `FileTest`, `Dir`; `ARGF`, `gets`, `open` |
| `object.blood` | methods of every object: `dup`, `send`, `inspect`, `instance_variable_get` |
| `nil.blood` | `nil`, `true` and `false` |
| `method.blood` | `Method` and `UnboundMethod` |
| `enumerator.blood` | `Enumerator` and the classes in it, `to_enum` |
| `errno.blood` | `SystemCallError` and `Errno`, complete |
| `binding.blood` | `Binding`, `Kernel#binding` |
| `stringio.blood` | `StringIO`, which is only there after `require "stringio"`: `define` makes the class then |
| `module.blood` | `Module`, `Class` and `Refinement`; the lookup that sees refinements is in `vm/refine.blood` |
| `vm/library.blood`, `vm/pretty.blood` | libraries for `require`: `monitor`, `tempfile`, `pp` and others |
| `rational.blood`, `complex.blood` | also `Rational()` and `Complex()` |

### Defining natives

| | |
|---|---|
| `vm.def(class, name, native, min, max)` | a public method |
| `vm.def_private(...)` | a private one, such as `initialize` |
| `vm.def_single(...)` | a method of the class itself: `Array.[]` |
| `vm.def_keywords(...)` | a public method that takes keywords |
| `vm.def_keywords(vm.singleton_class(.Obj(class)), ...)` | the same for a method of the class itself |
| `vm.def_alias(class, new, old)` | a second name |
| `vm.def_primitive(name, native)` | `Primitive.name(...)`, for the prelude only |
| `vm.def_function(module, name, native, min, max)` | a module function: `Math.sqrt`, and `sqrt` where `Math` is included |
| `vm.function(name, native, min, max)`, `vm.function_keywords(...)` | the same for `Kernel`, such as `puts` |
| `vm.set_const(class, vm.symbols.intern("PI"), v)` | a constant |

`min` and `max` count the positional arguments. `max` is `NONE` when there is no limit. The
interpreter has checked them before your native runs.

## A native from start to end

`String#delete_prefix`. Three edits in `vm/core/string.blood`:

```blood
// in enum StringFn
DeletePrefix, DeletePrefixSelf

// in StringFn.define
vm.def(c, "delete_prefix", .String(.DeletePrefix), 1, 1)
vm.def(c, "delete_prefix!", .String(.DeletePrefixSelf), 1, 1)

// in StringFn.run, where `me` is the receiver, `s` its place in the pool, `other` argument 0
.DeletePrefix | .DeletePrefixSelf => {
    if f is .DeletePrefixSelf { vm.check_frozen(me)? }
    let prefix = vm.bytes_of(vm.to_str(other)?)
    // `to_str` can have changed the receiver, so look at it only now.
    let found = std.bytes.starts_with(vm.heap.strings[s].bytes, prefix)
    let rest = vm.heap.strings[s].bytes.view_of()[(if found { prefix.len() } else { 0 })..].to_vec()
    if f is .DeletePrefix { return vm.heap.new_string(Cls.STRING, RString { bytes: rest, encoding: vm.heap.strings[s].encoding }) }
    if !found || prefix.is_empty() { return .Nil }
    vm.heap.strings[s].bytes = rest
    me
},
```

Then write a Ruby file that calls the method in every way you can think of, wrong ones too, and run
`scripts/build.sh` and `scripts/compare.sh FILE`. When it shows nothing, add the cases worth keeping
to `cli/string_tests.blood`.

### Values

`Val` is 16 bytes and copies freely: `.Nil`, `.True`, `.False`, `.Int(i64)`, `.Flo(f64)`, `.Sym(u32)`
and `.Obj(u32)`. `.Undef` means "nothing here" inside the interpreter and must never reach a program:
`v.or_nil()` turns it into `nil`. `v.truthy()` tests as Ruby does, `v.same(w)` is `equal?`, and
`Val.bool(b)` makes `true` or `false`.

Integers that do not fit `Int` are objects with `Body.Big`. `vm.is_integer(v)` covers both kinds.

An object's data is in a pool, by kind. `vm.heap.body(v)` says which and where:

```blood
if vm.heap.body(v) is .Array(a) { let n = vm.heap.arrays[a].len() }
let .String(s) = vm.heap.body(v) else { return .Nil }
```

`a` stays good for as long as the object lives, even when the array grows. What is *in* the array can
change with every call into Ruby. So after such a call, ask for `len()` again.

### Arguments

| | |
|---|---|
| `vm.recv(args)` | `self` |
| `vm.arg(args, i)` | argument `i` from 0, or `nil` when it was not given |
| `args.count` | how many there are, to tell a missing one from `nil` |
| `vm.args_from(args, i)` | the rest, as a `Vec<Val>`: for `*items` |
| `vm.named(args, ["exception", "base"])?` | values of these keywords, `.Undef` where missing. Raises for others |
| `args.block` | the block, to pass on. `.None` when there is none |

`named` needs `def_keywords`. With plain `def`, keywords arrive as in CRuby: as one hash, the last
argument.

### Conversions

Each takes the value as it is when it has the right kind, and otherwise calls the conversion method
or raises the `TypeError` that CRuby raises.

| | |
|---|---|
| `vm.to_i64(v)?` | a count or an index. Raises `RangeError` when too big |
| `vm.to_i32(v)?` | the same where CRuby has a C `int`: digits, depth, radix |
| `vm.count_argument(v, "negative array size")?` | a count that may not be negative, with that message |
| `vm.to_integer(v)?` | an integer of any size, as a `Val` |
| `vm.to_str(v)?`, `vm.to_ary(v)?`, `vm.to_hash(v)?` | a string, array or hash |
| `vm.array_or_undef(v)?`, `vm.string_or_undef(v)?` | the same, but `.Undef` when `v` has no such conversion |
| `vm.to_name(v)?` | a symbol or string as a symbol number |
| `vm.bytes_of(v)`, `vm.list_items(v)` | a copy of a string's bytes, of an array's elements |
| `vm.to_s(v)?` | what `"#{v}"` gives, a string |
| `vm.inspect(v)?` | the bytes that `inspect` gives |
| `vm.span(args, len)?` | `(start, count)` for `[i, n]` and `[range]`, or `.None` when outside |

### Making values

`vm.new_str("text")`, `vm.new_bytes(bytes)`, `vm.new_array(items)`, `vm.new_hash()`,
`vm.hash_set(hash, key, value)?`, `vm.new_range(first, last, exclusive)?`, `vm.sym("name")`. With a
class or encoding of your own choice: `vm.heap.new_string(class, RString { bytes, encoding })`,
`vm.heap.new_array(class, RArray.from_vec(items))`, `vm.heap.new_object(class)`.

`vm.new_str` and `vm.new_bytes` make UTF-8 strings. `vm.new_string(bytes, encoding)` makes one in an
encoding, see [Text and encodings](#text-and-encodings) for more. `vm.new_ascii(bytes)` makes a US-ASCII
one when the bytes allow it, as CRuby does for `to_s` of numbers and for much of `inspect`. `vm.new_shown(bytes)` makes a
BINARY one when it can, as CRuby does for error messages and `#<Object:0x...>`. `vm.raise` does that itself.

Before making something whose size comes from the program, check it against `RString.MAX_LEN` or
`RArray.MAX_LEN` and raise `ArgumentError`. Running out of memory cannot be rescued.

### Errors

```blood
fail vm.raise(Cls.ARGUMENT_ERROR, "negative argument")
```

`raise` makes the exception with its backtrace, `fail` throws it. Special cases:

| | |
|---|---|
| `vm.check_frozen(me)?` | `FrozenError`. Call it before any change, also when nothing would change |
| `vm.check_open(me)?` | the same, with what the object's own `inspect` gives in the message. For anything that holds objects of the program |
| `fail vm.wrong_arguments(given, min, max)` | `ArgumentError`, when the count depends on more than `min` and `max` |
| `fail vm.name_error(Cls.NAME_ERROR, message, name, receiver)` | `NameError` and `NoMethodError` |
| `fail vm.not_comparable(a, b, "comparator returned nil")` | "comparison of A with B failed" |
| `fail vm.system_error("ENOENT", detail)` | an error in `Errno`, with its text |
| `catch { e => fail vm.ruby_error(e) }` | what `ruby.num` and `ruby.text` fail with, as the exception it stands for |
| `vm.type_text(v)`, `vm.short_text(v)` | how messages name a value: see their comments |

`KeyError` with its `key` and `receiver` is easiest from the prelude.

A `?` passes every `Unwind` on. Do not catch it, except to clean up: put the work in a `try` block,
clean up, and then use `?` on the result (see `array_inspect`).

### Calling Ruby

`vm.call(on, Id.SUCC, [arg])?` calls a method and waits. Names without a constant in `Id`:
`vm.symbols.intern("succ")`. `vm.check_call(v, name)?` does so only when `v` has the method. Also `vm.responds(v, name)?`, `vm.equal(a, b)?`, `vm.eql(a, b)?`,
`vm.hash_code(v)?` and `vm.compare(a, b)?`. Those go straight to the answer for numbers and strings.

When the call is the *last* thing the native does, end with it instead of waiting. That uses no
native stack at all:

```blood
return vm.then_call(args, on, name, [arg], 0, args.block)?
```

It gives the native's value, or `.Undef` when the interpreter still has to run the method. Return
either as it is. `vm.then_block(...)` does the same for a block with another `self`, as
`instance_eval` needs. Never use the two in a `Primitive`.

## Keeping values alive

The collector frees every object it cannot reach. It looks at the value stack, constants, globals and
what hangs on them. **It does not look at Blood variables.** It only runs while Ruby code runs, so:

> A value in a Blood variable is safe until you call something with `needs { Host }`, such as
> `vm.call`, `vm.to_s` or `vm.equal`. After that it is only safe if it is `self`, an argument, inside
> one of those, or was passed to `vm.root(v)` before.

`vm.root(v)` keeps `v` until the native returns.

```blood
// WRONG: `out` is nowhere but here, and `to_s` can run a method that allocates.
let out = vm.new_array([])
for v in vm.list_items(me) {
    let text = vm.to_s(v)?
    if vm.heap.body(out) is .Array(o) { vm.heap.arrays[o].push(text) }
}

// RIGHT: `out` is rooted, and what is in it is reachable from it.
let out = vm.new_array([])
vm.root(out)
for v in vm.list_items(me) { ... the same ... }
```

```blood
// WRONG: the first results are gone by the time the last one is there.
let keys: Vec<Val> = []
for v in items { keys.push(vm.call(v, name, [])?) }
let list = vm.new_array(keys)

// RIGHT
for v in items {
    let key = vm.call(v, name, [])?
    vm.root(key)
    keys.push(key)
}
```

```blood
// RIGHT without `root`: nothing here can run Ruby code.
let out: Vec<Val> = []
for v in vm.heap.arrays[a].view() { if !(v is .Nil) { out.push(v) } }
vm.new_array(out)
```

More to know:

- `items` in the second example is a copy of an argument's elements. A call can take them out of the
  argument, and then the copy is all there is. Read elements one by one with `get(i)`, or root them.
- What `to_str`, `to_ary`, `to_hash` and `to_integer` give is rooted for you. What `call`,
  `call_block` and `to_s` give is not.
- Bytes, strings (`str`) and numbers are not objects. They need nothing.
- In the prelude none of this matters.

`BLOOD_RUBY_GC_STRESS=1` collects at every chance, so that a forgotten root shows at once: as a
wrong value, or as an "index out of bounds" trap. `scripts/compare.sh` and every test in `cli/` run
with it as well.

## The prelude

Ordinary Ruby, with these differences:

- `Primitive.name(value, ...)` runs a native directly. The first argument is its receiver. Use it for
  what a program must not be able to redefine: `Primitive.array_at(self, i)`, not `self[i]`.
- `@name` is a **hidden** instance variable. Programs do not see it in `instance_variables` or
  `inspect`. From Blood it is `vm.ivar_get(v, vm.symbols.intern("name"))`, without the `@`.
- Prelude methods do not show in backtraces, as C methods do not in CRuby.
- Programs can see every method you define, with `private_methods` for example. A helper gets two
  underscores and is private: `def __split_where`. For anything called often, a primitive is better.
- `$~ = match` sets the caller's `$~`, not one of the method's own. `eval` does not work there.

For all classes (`vm/core/primitive.blood`):

| | |
|---|---|
| `Primitive.to_long(v)`, `to_int(v)` | an integer that fits 64 bits or 32 bits, or the right error |
| `Primitive.to_array(v)`, `to_string(v)`, `to_hash(v)` | the implicit conversions |
| `Primitive.to_symbol(v)` | a method name and the like, from a symbol or a string |
| `Primitive.check_frozen(self)` | raises `FrozenError` |
| `Primitive.order(a <=> b, a, b)` | -1, 0 or 1, or raises because they do not compare |
| `Primitive.type_name(v)` | `nil`, `true`, `false` or the class, for messages |
| `Primitive.default_inspect(v)` | `#<Class:0x...>` |
| `Primitive.shown(text)` | the text with the encoding of `vm.new_shown` |
| `Primitive.start_visit(a, b)`, `end_visit(nil)` | for methods that go into nested values, see below |

`Library__` is a module of helpers for the prelude that programs cannot see. Add yours with `module
Library__; def self.name ...; end` in the file of your class. One that others need too:
`Library__.arithmetic_sequence(receiver, :step, words, first, last, step, exclude_end)` gives the
`Enumerator::ArithmeticSequence` for `Numeric#step`, `Range#step` and `Range#%` without a block. `words` are
the arguments as the program wrote them, for `inspect`.

A class whose objects can contain themselves (`Struct`, `Set`) has to notice in `inspect`, `==`, `eql?`
and `hash`:

```ruby
def inspect
  return "#<Set: {...}>" unless Primitive.start_visit(self, self)
  begin
    ...
  ensure
    Primitive.end_visit(nil)
  end
end
```

For `==`, visit `self` and `other`. `end_visit` only runs after a `start_visit` that gave true.

The shape of a method that takes a block:

```ruby
def select
  return to_enum(__callee__) { size } unless block_given?
  out = []
  i = 0
  while i < Primitive.array_length(self)
    item = Primitive.array_at(self, i)
    Primitive.array_push(out, item) if yield(item)
    i += 1
  end
  out
end
alias filter select
```

- `yield` and `block_given?` are cheaper than `&block`, which makes a `Proc`.
- `__callee__` is the name it was called by, so that `filter` gives an enumerator for `filter`. The
  block after `to_enum` gives the enumerator's size.
- The loop asks for the length each time, because the block can change the array.
- The block can leave with `break`, `throw` or an exception. If the object would be left half done,
  use `ensure`: see `select!`.
- An optional argument where `nil` means something: `def first(count = (missing = true; nil))`.

## Classes with state of their own

- **Ruby values only**: hidden instance variables, set in `initialize` in the prelude. `Enumerator`
  does this. Allocation, `dup`, subclasses and the collector work without any effort.
- **Blood data**, such as the state of a random generator or a compiled pattern: a variant of `RData`
  in `vm/data.blood`. `vm.set_data(v, .Random(...))` stores it, `vm.heap.data[at]` with `vm.data_at(v)`
  reads it, `vm.take_data(v)` takes it out to change it. No `Val` may be in it. Those go in hidden
  instance variables next to it. `Random`, `Regexp` and `MatchData` have a variant. If you need another
  one, report it.

A `hash` and `eql?` of your own, native or not, is all it takes for your objects to work as hash keys.

Neither needs a change to the heap. If you think you need a new `Body`, ask the owner of the VM.

## Numbers

The arithmetic is in the package `ruby.num`: exact integers of any size, rounding, conversion to and
from floats. `blood map --sig num` lists it. `vm/number.blood` connects it to values:

| | |
|---|---|
| `vm.int_of(v)`, `vm.int_val(n)` | an integer value as a `ruby.num.Int`, and back. Small ones cost nothing extra |
| `vm.num_val(n)` | a `ruby.num.Num`, which can be an integer, float or rational |
| `vm.int_arith(.Add, a, b)?`, `vm.int_compare(a, b)` | integers only |
| `vm.number_arith(.Add, a, b, Id.ADD)?` | any numbers, with `coerce` for the rest |
| `vm.real_compare(a, b)?` | integers, floats and rationals. `.None` with NaN |
| `vm.is_integer(v)`, `vm.is_real(v)`, `vm.is_negative(v)` | |
| `vm.int_to_float(v)`, `vm.real_to_float(v)` | rounded as CRuby does |
| `vm.int_text(v, 10)` | the digits, as `str` |
| `vm.ratio(v)`, `vm.reduced_rational(n, d)` | a rational's two halves, and making one |
| `vm.rounding(args, how)?` | the arguments of `round`, `floor`, `ceil`, `truncate` |
| `Host.math(.Sin, x, 0.0)` | the functions of the C library, for the same last bit as CRuby. `x.sqrt()` is exact |

Most of `ruby.num` can fail with a `RubyError`, which `vm.ruby_error` turns into the exception:

```blood
let root = vm.int_of(me).isqrt() catch { e => fail vm.ruby_error(e) }
vm.int_val(root)
```

## Text and encodings

Text is in the package `ruby.text` (`blood map --sig text`): what the 103 encodings are, characters in
all of them, `Float#to_s`, `inspect` and `dump`, parsing numbers, `format`, case, conversion. The facts
about encodings, letters and conversions are generated from CRuby by the programs in `text/tools`.
`vm/text.blood` connects it: `inspect_string(s)`, `inspect_symbol(name)`, `inspect_key(name)` and
`vm.format(format, args)?`.

`RString.encoding` is a `ruby.text.Encoding`. A string can hold any bytes in any encoding, so nothing may
count on whole characters. `.Utf8`, `.UsAscii` and `.Binary` are most of all text. Ask for them first when
that saves work, and never take "not UTF-8" to mean one byte for a character:

- `e.is_ascii_compatible()` is false for UTF-16, UTF-32 and the encodings that Ruby only knows by name.
  There, an ASCII byte is no ASCII character. `ruby.text.is_ascii_text(bytes, e)` asks for both.
- In Shift_JIS, Big5, GBK and GB18030 a character can end with a byte that is a letter or `\`. To find
  text, use `ruby.text.find_text`, and to know whether a place is between characters, `char_head`.
- `ruby.text.char_at(bytes, at, e)` gives the character at `at` or `.None`, `char_width` how far to go in
  any case, and `push_code(mut out, code, e)` writes one. `text/parts.blood` cuts and searches by characters.

| | |
|---|---|
| `vm.append(mut out, v)?`, `vm.append_text(mut out, text)?` | adds a string, or an `RString`, to an `RString`. Picks the common encoding, or raises `Encoding::CompatibilityError` |
| `vm.text_of(v)` | the bytes and encoding of a string |
| `vm.new_string(bytes, e)` | a string in an encoding |
| `vm.encoding_val(e)`, `vm.encoding_of(v)` | the `Encoding` object of an encoding, and back |
| `vm.to_encoding(v)?` | an encoding argument, an object or a name |
| `s.char_count()`, `s.byte_at(i)`, `s.chars_before(at)` | characters to bytes and back, on an `RString` |
| `vm.external`, `vm.internal`, `vm.locale` | the encodings of the program |

**`inspect`** answers in `vm.shown`, the default internal or else external encoding, and escapes what that
cannot show. `vm.inspect(v)?` gives such bytes, and `vm.inspect_text(v)?` the same with their encoding.
Messages are put together in UTF-8: use `vm.inspect_str(v)?`, `vm.class_text(class)` and
`vm.symbols.text(name)` there. `vm.name_error` and `vm.named_message` put a name back as it was.

**From outside.** Arguments, file names, the environment and what is read have an encoding that depends on the
program and the locale, and `vm/outside.blood` knows which: `vm.new_outside(bytes, e)`, which converts to
the default internal encoding as well, `vm.new_path(bytes, e)`, `vm.new_locale(bytes)`,
`vm.new_external(bytes)`. `vm.to_path(v)?` gives the file system's own form of a path, and
`vm.path_as_given(path)` what the program had. Text on its way in and out of a file goes through
`vm/file_text.blood`.

## Regular expressions

The engine is the package `ruby.regex`, and `vm/regexp.blood` is all you need of it. A native that
searches:

```blood
let subject = vm.subject(str)                      // `str` is a string. Convert it first.
if !vm.search(re, subject, 0, .Forward)? { return .Nil }
let whole = vm.group(0)                            // Some((start, end)), in bytes
let first = vm.group(1)                            // .None when group 1 took no part
```

- `re` is a `Regexp` value. `vm.check_regexp(v)?` raises the usual `TypeError` for anything else.
- The third argument is the byte to start from: 0, or the end of the match before. `.Forward` finds the
  first match from there on, `.Backward` the last one that starts there or earlier (`rindex`), `.Here`
  one that starts exactly there (`start_with?`). After an empty match, go on one
  *character* later.
- `vm.group` tells about the last search only. Read what you need before the next one, and before
  anything that can run Ruby code.
- `false` always means "no match". A search that cannot be done raises: a string that is not valid in
  its encoding, encodings that do not go together, or a pattern that takes too many steps
  (`Regexp::TimeoutError`). Pass that on with `?`.
- The engine reads text as it is, but for UTF-16, UTF-32 and CESU-8, which it takes through UTF-8. You do
  not see that: places are always bytes of your string.
- `subject` looks through the whole string once, to know whether it is ASCII. Make it once and use it
  for all searches in that string. It is good for as long as the string does not change.
- For a pattern argument that is a string, search for the bytes with `find_bytes`. When it has to be a
  pattern: `vm.quote_regexp(str)` gives the source, `vm.new_regexp(source, options, encoding)?` the
  `Regexp`.

**`$~`.** Methods that match have to set it, also to `nil` when there was no match:

```blood
let m = if found { vm.new_match(re, subject) } else { Val.Nil }
vm.set_match(m)
```

`vm.search_match(re, subject, from, .Forward)?` is search, `new_match` and `set_match` in one, and gives
the match or `nil`. `set_match` always sets the `$~` of the program code that called, however many
natives and prelude methods are in between. `$1`, `$&` and the like follow from it. `vm.last_match()`
reads it.

`new_match` keeps the string, so it copies one that is not frozen. When you make many matches in one
string, as `scan` and `gsub` with a block do, freeze a copy first and search in that.

A method with a block that needs `$~` in the block (`gsub`, `scan`): let a primitive find all the matches
and return them as an array, then walk it in the prelude with `$~ = match` before each `yield`. Set it
once more after the last one, because the block can match something too.

To read a match: `vm.match_text(m, i)` (a new string or `nil`), `vm.match_group(m, i)` (start and end in
bytes), `vm.match_count(m)`, `vm.match_string(m)`, `vm.match_regexp(m)`, `vm.named_group(m, name)`, and
`match_index(mut vm, m, v)?` for an argument that is a number or a name. The names of a pattern are in
`names` of the `ruby.regex.Regex` that `vm.heap.data[vm.data_at(re)]` holds as `.Regexp`.

## The outside

`ruby.vm` cannot reach the operating system. What it needs is in `service Host` in `vm/host.blood`:
output, random bytes, the clocks, the time zone, the numbers of the process and its user, math. If you
need more, report it. Print with `vm.write_out(bytes)`, not `Host.write`: it is buffered.

Files, processes and signals are there too, but use what is made of them in `vm/files.blood`,
`vm/path.blood` and `vm/signals.blood`: `vm.file_to_write(io)?`, `vm.write_bytes(f, bytes)?`,
`vm.read_line(...)`, `vm.to_path(v)?`, `vm.os_error(e, detail)`.

**A native that has to wait** for a file, a process or a time must let other threads run meanwhile.
`vm.wait_again(Wait { fd, write })?` or `Wait { until: vm.now() + nanoseconds }` stops the native, and
**runs it again from its start** when the time has come. So call it before the native changes anything,
and look first whether there is still a reason to wait. In the prelude, `Primitive.thread_block(nanoseconds
or nil, false)` waits, and goes on after it. Threads only switch where something waits or in the
program's own code, so what a prelude method does between two waits happens in one piece.

`GC.start` is `vm.request_collection()`, `GC.disable` sets `vm.heap.paused`, and `vm.heap.runs` counts
collections.

## Testing

1. `scripts/build.sh`, then `scripts/compare.sh FILE` runs a Ruby program with CRuby and with ours,
   plain and with GC stress, and shows what differs.
2. Tests are pairs of a program and its output in `cli/<class>_tests.blood`. `check_programs` runs each
   twice, the second time with GC stress. In a Blood string `$$` is a dollar sign, `\"` a quote and `\\` a
   backslash. Copy the frame around `check_programs` from `cli/errno_tests.blood`.
3. The tests of one class alone:

   ```sh
   ~/.blood/bin/blood test cli/array_tests.blood
   ```

   A file without a test in it yet is an "unknown test target".
4. When one fails, this says which program and what it printed. It runs CRuby too, so it also finds
   outputs that were written down wrong:

   ```sh
   $(mise where ruby@4.1.0)/bin/ruby scripts/check_cases.rb cli/array_tests.blood
   ```
5. `scripts/check.sh` before a commit.

To find what is missing or wrong in a class, let every method meet every kind of argument, in both:

```sh
$(mise where ruby@4.1.0)/bin/ruby scripts/fuzz.rb '"abc"' '""'
```

It lists the methods whose results differ, each with its first case, and says so when ours crashed or
changed its answer under GC stress. Some arguments are objects that convert to anything and make
garbage on the way, which finds missing roots. A crash is always a bug. `Array` has a few differences
left, in which of two elements a message names first and the like.

## Never

- **Never trap.** A Ruby program must not be able to crash the interpreter. These trap in Blood:
  `+ - *` and unary `-` on integers that overflow, `/` and `%` by zero, an index out of bounds, a slice
  with its ends the wrong way round, and `.to_u64()`, `.to_u8()` and the like when the value does not
  fit. A number from a program can be `-2**63` or `2**63 - 1`. Check the range first, or use
  `checked_add`, `saturating_add`, or `vm.int_arith`, which goes on in big integers.
- **Never run a block from a native**, and never call `vm.call_block` for a method of a core class.
- **Never recurse in Blood without a limit.** Going into nested arrays or hashes, use a work list, as
  `flatten` does, or wrap each level in `vm.start_visit(a, b)?` and `vm.end_visit()`. They raise
  `SystemStackError` when it gets too deep, and tell you when a structure contains itself. After
  `start_visit` gave true, `end_visit` has to run on every way out, errors included.
- **Never keep a `Val`** in a Blood struct outside the heap, in `RData`, or in a global.
- **Never change an object before `check_frozen`.**
- **Never look at the tests of a gate to decide what a method does.** Look at CRuby.
