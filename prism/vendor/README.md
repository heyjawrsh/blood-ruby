# Prism 2.3.0

The parser of CRuby 4.1.0, taken from `prism/` in ruby/ruby at tag `v4.1.0` (commit `149c31e378308005379fb8ccaf649426ebb7a5e1`).

- `prism/`: files of the tag, unchanged. Left out: the CRuby extension, the C++ headers, and the JSON and pretty print outputs.
- `generated/`: what Prism's own templates give for `prism/config.yml`, rendered with CRuby 4.1.0.
- `LICENSE.md`: from the `prism-2.3.0` gem that ships with CRuby 4.1.0. The tag has no copy of its own.

Other copies of Prism that also call themselves 2.3.0 serialize differently, so do not mix them.

To do it again, with CRuby 4.1.0 and a ruby/ruby checkout at the tag:

```sh
ruby tools/vendor_prism.rb PATH_TO_CHECKOUT
ruby tools/gen_nodes.rb
```
