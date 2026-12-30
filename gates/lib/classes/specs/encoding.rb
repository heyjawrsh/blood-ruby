ClassSpec.define 'Encoding' do
  plain_allows(/Encoding::\w+/)
  kind('encoding') { pick(%w[Encoding::UTF_8 Encoding::BINARY Encoding::US_ASCII Encoding::UTF_8 Encoding::ASCII_8BIT Encoding::ISO_8859_1 Encoding::UTF_16LE Encoding::UTF_16BE Encoding::UTF_32LE Encoding::UTF_16 Encoding::Shift_JIS Encoding::EUC_JP Encoding::Windows_1252 Encoding::UTF_7 Encoding::ISO_2022_JP Encoding::Windows_31J]) }
  recv { value('encoding') }
  # they answer few questions, so there are few different calls
  few 'to_s', 'name', 'names', 'inspect', 'dummy?', 'ascii_compatible?', '_dump'
  kind('name') { chance(0.85) ? pick(['"utf-8"', '"UTF-8"', '"binary"', '"ASCII"', '"us-ascii"', '"latin1"', '"iso-8859-1"', '"UTF-16LE"', '"sjis"', '"eucJP"', '"CP1252"', '"external"', '"locale"', '"filesystem"', 'Encoding::UTF_8', '"utf8"', '"cp65001"', '"ANSI_X3.4-1968"', '"internal"']) : pick(['"nope"', 'nil', '1', ':utf_8', '""', 'ToStr.new("UTF-8")', '"UTF-8".encode("UTF-16LE")']) }
  kind('either') { pick([value('encoding'), '"abc"', '"\u00e9"', '"\xff".b', '"abc".b', '""', ':abc', ':"\u00e9"', '/a/', '/\u00e9/', '"abc".dup.force_encoding("US-ASCII")', '"a".encode("UTF-16LE")', 'nil', '1', '"\u00e9".encode("ISO-8859-1")', '[]']) }
  sigs <<~S
    ._load: name
    .compatible?: either either
    .find: name
    to_s name names inspect dummy? ascii_compatible?:
    _dump: | small
  S
  only_by_hand '.aliases', '.default_external', '.default_external=', '.default_internal', '.default_internal=', '.list', '.locale_charmap', '.name_list'
  few '._load'

  hand '.aliases', <<~'C'
    Encoding.aliases["BINARY"]
    Encoding.aliases["ASCII"]
    Encoding.aliases["CP1252"]
    Encoding.aliases["zork"]
    Encoding.aliases.class
    Encoding.aliases.size
    Encoding.aliases.keys.sort.first(8)
    Encoding.aliases(1)
  C
  hand '.list', <<~'C'
    Encoding.list.size
    Encoding.list.first(3)
    Encoding.list.include?(Encoding::UTF_8)
    Encoding.list.map(&:name).sort.first(20)
    Encoding.list.count(&:dummy?)
    Encoding.list(1)
  C
  hand '.name_list', <<~'C'
    Encoding.name_list.size
    Encoding.name_list.include?("UTF-8")
    Encoding.name_list.include?("BINARY")
    Encoding.name_list.first(3)
    Encoding.name_list(1)
  C
  hand '.locale_charmap', <<~'C'
    Encoding.locale_charmap
    Encoding.locale_charmap(1)
  C
  hand '.default_external', <<~'C'
    Encoding.default_external
    Encoding.default_external(1)
  C
  hand '.default_internal', <<~'C'
    Encoding.default_internal
    Encoding.default_internal(1)
  C
  # both put back what was there, for the calls that follow
  hand '.default_external=', <<~'C'
    begin; Encoding.default_external = "US-ASCII"; Encoding.default_external; ensure; Encoding.default_external = "UTF-8"; end
    begin; Encoding.default_external = Encoding::BINARY; Encoding.find("external"); ensure; Encoding.default_external = "UTF-8"; end
    begin; Encoding.default_external = nil; ensure; Encoding.default_external = "UTF-8"; end
    begin; Encoding.default_external = "nope"; ensure; Encoding.default_external = "UTF-8"; end
    begin; Encoding.default_external = 1; ensure; Encoding.default_external = "UTF-8"; end
  C
  hand '.default_internal=', <<~'C'
    begin; Encoding.default_internal = "UTF-8"; Encoding.default_internal; ensure; Encoding.default_internal = nil; end
    begin; Encoding.default_internal = Encoding::US_ASCII; Encoding.find("internal"); ensure; Encoding.default_internal = nil; end
    begin; Encoding.default_internal = "nope"; ensure; Encoding.default_internal = nil; end
    begin; Encoding.default_internal = 1; ensure; Encoding.default_internal = nil; end
  C
  hand '.compatible?', <<~'C'
    Encoding.compatible?("a", "b".b)
    Encoding.compatible?("\u00e9", "\xff".b)
    Encoding.compatible?("\u00e9", "a".b)
    Encoding.compatible?("", "\xff".b)
    Encoding.compatible?(Encoding::UTF_8, Encoding::US_ASCII)
    Encoding.compatible?("a", Encoding::BINARY)
  C
  hand 'inspect', <<~'C'
    Encoding::UTF_7.inspect
    Encoding::BINARY.inspect
    Encoding::UTF_8.inspect
  C
  hand 'to_s', <<~'C'
    Encoding::UTF_8.dup
    Encoding::UTF_8.clone
    Encoding.new
    Encoding::UTF_8 == Encoding.find("utf-8")
  C
  across 'to_s', <<~'C'
    Marshal.load(Marshal.dump(Encoding::UTF_8))
  C
end
