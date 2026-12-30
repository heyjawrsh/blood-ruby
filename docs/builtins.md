# Writing core classes

For authors of `vm/core/*.blood`. You need no knowledge of the interpreter beyond this page. The
example to copy from is `vm/core/array.blood`, with its tests in `cli/array_tests.blood`. For a class
that keeps Blood data in its objects, see `vm/core/random.blood`.

CRuby 4.1.0 decides what is right. Run it and look, for error messages too: many changed in 4.1.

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

A new file has to be entered in `vm/core/native.blood`, in alphabetical order: in `enum Native`, in
`Native.run`, in `define_natives`, and in `PRELUDE` if it has a Ruby part. That file is the only one
that all authors share, so keep changes there to those lines.

`Cls.ARRAY` and the like are in `vm/ids.blood`. When a native has to name a class that is not there
(to make an object of it, say), add it at the end of the list: a `Cls` constant with the next number,
and a `KnownClass` line, and count up the length of `KNOWN_CLASSES`. A class that only the prelude
uses needs none of that, `class Foo` is enough.

### Defining natives

| | |
|---|---|
| `vm.def(class, name, native, min, max)` | a public method |
| `vm.def_private(...)` | a private one, such as `initialize` |
| `vm.def_single(...)` | a method of the class itself: `Array.[]` |
| `vm.def_keywords(...)` | a public method that takes keywords |
| `vm.def_alias(class, new, old)` | a second name |
| `vm.def_primitive(name, native)` | `Primitive.name(...)`, for the prelude only |
| `vm.function(name, native, min, max)` | a `Kernel` function such as `puts` |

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
`vm.hash_set(hash, key, value)?`, `vm.new_range(first, last, exclusive)?`, `vm.sym("name")`,
`vm.big(n)` for a `BigInt`. With a class or encoding of your own choice: `vm.heap.new_string(class,
RString { bytes, encoding })`, `vm.heap.new_array(class, RArray.from_vec(items))`,
`vm.heap.new_object(class)`.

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
| `fail vm.wrong_arguments(given, min, max)` | `ArgumentError`, when the count depends on more than `min` and `max` |
| `fail vm.name_error(Cls.NAME_ERROR, message, name, receiver)` | `NameError` and `NoMethodError` |
| `fail vm.not_comparable(a, b, "comparator returned nil")` | "comparison of A with B failed" |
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
- Regular expressions and `eval` do not work there.

For all classes (`vm/core/primitive.blood`):

| | |
|---|---|
| `Primitive.to_long(v)`, `to_int(v)` | an integer that fits 64 bits or 32 bits, or the right error |
| `Primitive.to_array(v)`, `to_string(v)`, `to_hash(v)` | the implicit conversions |
| `Primitive.to_symbol(v)` | a method name and the like, from a symbol or a string |
| `Primitive.check_frozen(self)` | raises `FrozenError` |
| `Primitive.order(a <=> b, a, b)` | -1, 0 or 1, or raises because they do not compare |
| `Primitive.type_name(v)` | `nil`, `true`, `false` or the class, for messages |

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
- **Blood data**, such as the state of a random generator or a compiled pattern: add a variant to
  `RData` in `vm/core/data.blood`. `vm.set_data(v, .Random(...))` stores it, `vm.heap.data[at]` with
  `vm.data_at(v)` reads it, `vm.take_data(v)` takes it out to change it. No `Val` may be in it. Those
  go in hidden instance variables next to it.

Neither needs a change to the heap. If you think you need a new `Body`, ask the owner of the VM.

## Numbers and text

`vm/number.blood` is the only place that knows how big integers and rationals are computed, and
`vm/text.blood` the only place that formats floats, parses numbers and knows UTF-8. Call what is there.
When something is missing, add it there and not in the class file: these two will be replaced by the
packages `ruby.num` and `ruby.text`.

## The outside

`ruby.vm` cannot reach the operating system. What it needs is in `service Host` in `vm/vm.blood`:
output, random bytes, the time. A new need is a new function there, and its implementation in
`layer Live` in `cli/run.blood`. Print with `vm.write_out(bytes)`, not `Host.write`: it is buffered.

## Testing

1. `scripts/build.sh`, then `scripts/compare.sh FILE` runs a Ruby program with CRuby and with ours,
   plain and with GC stress, and shows what differs.
2. Tests are pairs of a program and its output in `cli/<class>_tests.blood`. `check_programs` runs each
   twice, the second time with GC stress. In a Blood string `$$` is a dollar sign and `\"` a quote.
3. `$(mise where ruby@4.1.0)/bin/ruby scripts/check_cases.rb cli/array_tests.blood` checks that CRuby
   gives the outputs written there.
4. `scripts/check.sh` before a commit.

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
