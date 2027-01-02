# Streams in many states. Opening and preparing one must not raise, or its calls are dropped, so each
# state only uses what its mode allows.
module Streams
  LINES = ['""', '"abc"', '"hello"', '"abc\ndef\nghi\n"', '"hello world"', '"a\nb\nc"', '"one\n\n\ntwo\nthree\n\n"', '"1,2,,3"', '"\n\nab\n"', '"line one\nline two"', '"hello\nlow\n"'].freeze
  ODD_LINES = ['"h\u00e9llo\n\u65e5\u672c\u8a9e\n"', '"\u65e5\u672c\u8a9e"', '"\u{1F600}a\nb"', '"\u00e9t\u00e9"', '"e\u0301x\n"', '"\xff\x00\xfe\n\x80".b', '"abc\ndef\n".b', '"\xE3\x81"', '"a\xffb\n\xE3\x81\x82"', '"a\r\nb\r\n"', '"\0nul\0\n"',
               '"abc\n".dup.force_encoding("US-ASCII")', '"caf\xe9\nx".dup.force_encoding("ISO-8859-1")', '"a\0\n\0b\0".dup.force_encoding("UTF-16LE")', '"\xEF\xBB\xBFabc\n"', 'Str.new("sub\nclass")'].freeze
  ANY = ['', '', '', '', '', ', "r+"', ', "r+"', ', "a+"', ', "r+b"', ', IO::RDWR', ', 2', ', IO::RDWR | IO::APPEND', ', "r+:utf-8"', ', mode: "r+"', ', "w+"'].freeze
  READ = [', "r"', ', "r"', ', "rb"', ', IO::RDONLY', ', 0', ', "r:utf-8"', ', "r:iso-8859-1"', ', "rt"', ', mode: "r"', ', "r:binary"', ', "r:utf-8:utf-16le"'].freeze
  WRITE = [', "w"', ', "a"', ', "a"', ', "wb"', ', IO::WRONLY', ', 1', ', IO::WRONLY | IO::APPEND', ', "w:utf-8"', ', IO::WRONLY | IO::TRUNC', ', "ab"'].freeze
  MOVES = ['i.pos = 1', 'i.pos = 2', 'i.pos = 3', 'i.pos = 4', 'i.pos = 5', 'i.seek(0, 2)', 'i.pos = 30', 'i.pos = 15'].freeze
  READS = ['i.read', 'i.lineno = 7', 'i.gets', 'i.gets', 'i.read(2)', 'i.getc', 'i.gets; i.gets', 'i.readlines'].freeze
  WRITES = ['i.write("XY")', 'i.write("XY"); i.pos = 1', 'i.pos = 9; i.write("z")', 'i.ungetc("Q")', 'i.ungetbyte(81)', 'i.getc; i.ungetc("\n")', 'i.truncate(2)', 'i.pos = 1; i.ungetc("\u00e9")', 'i.pos = 2; i.truncate(0)'].freeze

  # `main` is the mode that most of the streams get beside read and write: READ or WRITE
  def stream(main)
    text = chance(0.7) ? pick(LINES) : pick(ODD_LINES)
    mode = rng.rand < 0.72 ? ANY : rng.rand < 0.8 ? main : main.equal?(READ) ? WRITE : READ
    unless plain
      return 'StringIO.new(nil)' if rng.rand < 0.02
      text, mode = "#{text}.freeze", READ + [''] * 10 if rng.rand < 0.06
    end
    text = "y[0] = #{text}" if rng.rand < 0.2 # shared with a place that is looked at afterwards
    open = "StringIO.new(#{text}#{pick(mode)})"
    steps = MOVES
    steps += READS unless mode.equal?(WRITE)
    steps += WRITES if mode.equal?(ANY)
    done = case rng.rand
           when 0..0.35 then []
           when 0.35..0.9 then [pick(steps)]
           else [pick(steps), pick(mode.equal?(ANY) ? %w[i.close i.close_read i.close_write] : ['i.close', mode.equal?(WRITE) ? 'i.close_write' : 'i.close_read'])] end
    done.empty? ? open : "(i = #{open}; #{done.join('; ')}; i)"
  end

  def k_source = stream(READ)
  def k_sink = stream(WRITE)
  def k_lines = chance(0.7) ? pick(LINES) : chance(0.85) ? pick(ODD_LINES) : pick(['nil', '5', ':a', 'ToStr.new("conv\n")', 'ToStr.new(1)', '"abc".freeze', '["a"]'])
  def b_stream = pick(['{ |i| i.read }', '{ |i| i.gets }', '{ |i| i.string }', '{ |i| i }', '{ |i| y << i.pos << i.closed?; i.close; 3 }', '{ |i| break i }', '{ 5 }', '{ |i| y << i.eof?; i.getc }', '{ |i| i.write("xy"); i.string }', '{ |i| i.each_line { |l| y << l } }'])
end
Generator.include Streams

ClassSpec.define 'StringIO' do
  preamble "require 'stringio'"
  inherited_beyond 'Object', 'Enumerable'
  look '"string=#{r.string.inspect} #{r.string && r.string.encoding} pos=#{r.pos} lineno=#{r.lineno} eof=#{r.closed_read? ? "-" : r.eof?} closed_read=#{r.closed_read?} closed_write=#{r.closed_write?} encoding=#{r.external_encoding}"'

  kind('mutation', 'r.write("Z")', 'r.rewind', 'r.string = "new\nline\n"', 'r.close', 'r.gets', 'r.ungetc("Q")', 'r.truncate(0)', 'r.pos = 1')
  recv { k_source }
  recv_for('write << print puts printf putc syswrite write_nonblock truncate ungetc ungetbyte close_write closed_write? reopen string=') { k_sink }

  kind('mode') { chance(0.85) ? pick(['"r"', '"w"', '"a"', '"r+"', '"w+"', '"a+"', '"rb"', '"wb"', '"r+b"', '"rt"', '"r:utf-8"', '"w:binary"', '"r+:iso-8859-1"', 'IO::RDONLY', 'IO::WRONLY', 'IO::RDWR', 'IO::RDWR | IO::TRUNC', 'IO::WRONLY | IO::APPEND', '0', '1', '2']) : pick(['"z"', '""', 'nil', '"rw"', '"rbt"', 'ToStr.new("r")', ':r', '1.5', '"r:nope"', '3', '"x"']) }
  kind('how') { pick(['"r"', '"w"', '"a+"', '"rb"', 'IO::RDONLY', '2', 'nil']) }
  kind('n') { chance(0.86) ? rng.rand(0..12).to_s : pick(%w[-1 nil 100 ToInt.new(2) 2**64 1.9 "2" -5 2**62]) }
  kind('at') { chance(0.86) ? rng.rand(0..12).to_s : pick(%w[-1 nil 100 ToInt.new(2) 2**64 1.9 "2" -5]) }
  kind('offset') { chance(0.9) ? rng.rand(-6..12).to_s : pick(%w[nil ToInt.new(2) 2**64 1.9 "2" -50]) }
  kind('whence') { chance(0.88) ? pick(%w[IO::SEEK_SET IO::SEEK_CUR IO::SEEK_END 0 1 2 1 2]) : pick(%w[3 -1 nil :SET :CUR :END :zork "0" ToInt.new(1)]) }
  # kept in y, so that what the buffer holds afterwards is compared too
  kind('buffer') { chance(0.88) ? pick(['y[1] = +"old"', 'y[1] = +""', 'y[1] = +"a longer buffer"']) : pick(['y[1] = "\u00e9".b', 'y[1] = +"\u00e9\u00e9"', '"old".freeze', 'nil', '5', 'ToStr.new(+"b")', ':a']) }
  kind('nil_') { 'nil' }
  kind('sep') { chance(0.86) ? pick(['","', '"\n"', '""', 'nil', '"l"', '"lo"', '"\n\n"', '"e"', '"b\n"', '" "']) : pick(['"\r\n"', '"\u00e9"', '"\u672c"', '5', ':a', 'ToStr.new("l")', '"\xff"', '"\n\n\n"', '"zzz"', '"l".b']) }
  kind('limit') { chance(0.88) ? rng.rand(1..9).to_s : pick(%w[0 -1 nil ToInt.new(3) 2**64 1.9 100]) }
  kind('flag') { chance(0.9) ? pick(%w[true true false]) : pick(%w[nil 1]) }
  kind('data') do
    next pick(['"xy"', '"new"', '"line\n"', '""', '"Z"', '12', '"a longer string"', ':sym', 'nil', '1.5']) if chance(0.75)
    pick(['"\u00e9"', '"\u65e5\u672c"', '"\xff\x80".b', '"\xe9".dup.force_encoding("ISO-8859-1")', '"\u00e9".encode("UTF-16LE")', '"a\0b"', 'ToS.new("s")', 'ToS.new(5)', 'ToStr.new("t")', '[1, "a"]', '{a: 1}', 'true', 'Str.new("q")', '2**64', '"\xE3"', 'y[0].to_s'])
  end
  kind('list') { chance(0.9) ? pick(['[1, 2]', '["a", "b\n"]', '[]', '[1, [2, [3]]]', '[nil]', '["a", nil, :b]', '[[], "x"]']) : pick(['ToAry.new([1, 2])', 'ToAry.new(3)', 'ToAry.new(nil)', '(z = [1]; z << z; z)', 'Ary[1]']) }
  kind('fmt') { f, a = format_call; [f, *a].join(', ') }
  kind('char') { chance(0.86) ? pick(['65', '"A"', '"xyz"', '10', '"\n"', '97']) : pick(['"\u00e9a"', '""', '256', '321', '-1', 'nil', '1.9', 'ToInt.new(66)', 'ToStr.new("q")', ':a', '233', '2**64']) }
  kind('back') { chance(0.8) ? pick(['"x"', '"Q"', '"abc"', '"\n"', '65', '""', '"a longer one"']) : pick(['"\u00e9"', '"\u65e5\u672c"', '233', '0x3042', 'nil', '"\xff".b', '"\xe9".dup.force_encoding("ISO-8859-1")', '-1', '1.9', ':a', 'ToStr.new("t")', 'ToInt.new(66)', '2**64', '0x110000']) }
  kind('backbyte') { chance(0.82) ? pick(['65', '120', '10', '"x"', '"abc"', '0', '255']) : pick(['256', '321', '-1', 'nil', '""', '"\u00e9"', '1.9', ':a', 'ToStr.new("t")', 'ToInt.new(66)', '2**64']) }
  kind('enc') { chance(0.88) ? pick(['"utf-8"', 'Encoding::UTF_8', '"binary"', 'Encoding::BINARY', '"us-ascii"', 'Encoding::US_ASCII', 'nil', '"iso-8859-1"']) : pick(['"utf-8:binary"', '"nope"', '5', '"utf-16le"', 'ToStr.new("utf-8")', '"bom|utf-8"', '"iso-8859-1:utf-8"', '""']) }
  kind('other') { chance(0.9) ? k_source : pick(['"abc"', 'nil', '5', 'r', 'Object.new']) }
  kind('number') { chance(0.88) ? pick(%w[0 1 5 100 -1]) : pick(%w[nil 2**64 1.9 "1" ToInt.new(3) 2**31]) }

  sigs <<~S
    .new initialize: | @3 lines | @4 lines mode | lines mode:how | lines binmode:flag | mode:how
    .open: | lines | lines mode | @3 lines &stream | @3 lines mode &stream | &stream
    read: | @3 n | n buffer | nil_ buffer | n >;r.read
    sysread readpartial: | @3 n | @2 n buffer
    read_nonblock: | @3 n | n buffer | n exception:flag | n buffer exception:flag
    pread: @3 n at | n at buffer
    getc getbyte readchar readbyte: | | >;r.pos | >;r.read
    gets: | @2 sep | @2 limit | @3 sep limit | chomp:flag | @2 sep chomp:flag | limit chomp:flag | @2 sep limit chomp:flag | sep limit >;$_ | sep >;r.gets
    readline: | @2 sep | @2 limit | @3 sep limit | chomp:flag | @2 sep chomp:flag | limit chomp:flag | @2 sep limit chomp:flag | sep >;$_
    readlines: | @2 sep | @2 limit | @3 sep limit | chomp:flag | @2 sep chomp:flag | limit chomp:flag | @2 sep limit chomp:flag
    each each_line: &map! | @2 sep &map! | @2 limit &map! | @3 sep limit &map! | chomp:flag &map! | sep chomp:flag &map! | sep limit chomp:flag &map!
    each_byte each_char each_codepoint: &map!
    write: | @2 data | data data | data* | data >;r.read | data >;r.write("!")
    <<: @3 data | data >;r<<"!"
    print: | data | data data | data*
    puts: | @2 data | data data | data* | @2 list | data list
    printf: @4 fmt | | data
    putc: char
    syswrite: data
    write_nonblock: @2 data | data exception:flag
    truncate: @2 at | at >;r.write("!")
    pos=: @2 offset | at >;r.getc | at >;r.write("!") | at >;r.gets
    seek: offset | @3 offset whence | at >;r.write("!") | at whence >;r.gets
    string=: @2 lines | lines >;r.gets
    reopen: | @2 lines | @2 lines how | other
    initialize_copy: other
    lineno=: number | number >;r.gets;r.lineno
    sync=: flag
    fcntl: | number | number number
    set_encoding: @3 enc | enc enc | enc >;r.read | enc >;r.gets(2)
    ungetc: @2 back | back >;r.read | back >;r.getc
    ungetbyte: @2 backbyte | backbyte >;r.read | backbyte >;r.getbyte
    close close_read close_write: | >;r.read | >;r.write("!")
    rewind: | >;r.gets;r.lineno | >;r.write("!")
    binmode closed? closed_read? closed_write? eof eof? external_encoding fileno flush fsync internal_encoding isatty length lineno pid pos set_encoding_by_bom size string sync tell tty?:
  S
  few 'fileno', 'flush', 'fsync', 'isatty', 'pid', 'sync', 'tty?', 'internal_encoding', 'fcntl', 'sync='

  hand '.new', <<~'C'
    require "stringio"
    StringIO.new.string.encoding
    StringIO.new("abc", "w")
    StringIO.new("abc", "w+")
    StringIO.new("abc", "a").pos
    r = StringIO.new("abc", "r"); r.write("x")
    r = StringIO.new("abc", "w"); r.read
    r = StringIO.new("abc".freeze); r.write("x")
    StringIO.new("abc".freeze, "w")
    StringIO.new("abc".freeze, "r+")
    StringIO.new("abc".freeze, "a")
    StringIO.new("abc", "z")
    StringIO.new(1)
    StringIO.new("abc", "r", 3)
    StringIO.new("abc", "r", mode: "r")
    StringIO.new("abc", zork: 1)
    StringIO.new(:abc)
    StringIO.new(nil)
    r = StringIO.new(nil); [r.read, r.gets, r.write("abc"), r.string, r.pos]
    s = +"abc"; i = StringIO.new(s, "w"); [s, i.string.equal?(s)]
    s = +"abc"; i = StringIO.new(s); i.string.equal?(s)
    s = +"abc"; i = StringIO.new(s); s << "def"; i.read
    s = +"abc"; i = StringIO.new(s); i.read; s << "def"; [i.eof?, i.read]
    s = +"abcdef"; i = StringIO.new(s); i.pos = 5; s.replace("ab"); [i.eof?, i.read, i.read(1), i.pos]
    StringIO.new("abc") { |i| y << i }
    Class.new(StringIO) { def extra; read.upcase; end }.new("abc").extra
    Class.new(StringIO) { def initialize; super("sub"); end }.new.read
    StringIO.ancestors.include?(Enumerable)
    StringIO.superclass
    StringIO.allocate.read
  C
  hand '.open', <<~'C'
    StringIO.open("abc") { |i| i.read }
    StringIO.open("abc") { |i| y << i.closed?; i }.closed?
    StringIO.open("abc") { |i| i }.string
    i = StringIO.open("abc"); [i.closed?, i.read]
    k = nil; begin; StringIO.open("abc") { |i| k = i; raise Boom, "x" }; rescue Boom => e; [e.message, k.closed?]; end
    StringIO.open(s = +"") { |i| i.puts "a"; i << 1 }; s
    StringIO.open("abc") { |i| i.close; 3 }
    StringIO.open("abc") { |i| break i.getc }
    StringIO.open("abc", "r") { |i| i.write("x") }
    StringIO.open(5) { |i| 1 }
  C
  hand 'initialize', <<~'C'
    r = StringIO.new("abc"); r.gets; r.send(:initialize, "new"); r.read
    r = StringIO.new("abc"); r.send(:initialize); r.string
    r = StringIO.new("abc"); r.close; r.send(:initialize, "z"); r.closed?
  C
  hand 'initialize_copy', <<~'C'
    r = StringIO.new("abcdef"); d = r.dup; d.read(2); [r.pos, r.read(1), d.pos]
    r = StringIO.new("abc"); d = r.dup; d.write("XY"); [r.string, r.pos, r.string.equal?(d.string)]
    r = StringIO.new("abc"); d = r.dup; d.close; [r.closed?, d.closed?, r.read]
    r = StringIO.new("abc"); r.close_write; r.dup.closed_write?
    r = StringIO.new("a\nb"); d = r.clone; d.gets; r.lineno
    r = StringIO.new("abc"); r.send(:initialize_copy, 5)
  C
  hand 'read', <<~'C'
    StringIO.new("h\u00e9llo").read.encoding
    StringIO.new("h\u00e9llo").read(2)
    StringIO.new("hello").read(2).encoding
    StringIO.new("h\u00e9llo").read(nil).encoding
    StringIO.new("hello").read(0).encoding
    r = StringIO.new("abc"); r.read; [r.read, r.read(nil), r.read(0), r.read(1)]
    r = StringIO.new("abc"); b = +"old buffer"; x = r.read(2, b); [x.equal?(b), b, b.encoding]
    r = StringIO.new("abc"); b = +"old"; r.read; x = r.read(2, b); [x, b]
    r = StringIO.new("h\u00e9"); b = "old".b; r.read(nil, b); [b, b.encoding]
    r = StringIO.new("h\u00e9"); b = +"old"; r.read(3, b); [b, b.encoding]
    r = StringIO.new("abc"); r.read(2, "old".freeze)
    r = StringIO.new("abc"); r.read(-1)
    r = StringIO.new("abc"); r.read("1")
    r = StringIO.new("abc"); r.read(1, 2)
    r = StringIO.new("abc"); r.read(1, +"", 3)
    r = StringIO.new("abc"); r.pos = 10; [r.read, r.read(1), r.pos]
    r = StringIO.new("h\u00e9llo"); r.pos = 2; r.read
    r = StringIO.new("abc"); r.close_read; r.read
    r = StringIO.new("abc"); r.close; r.read
    r = StringIO.new("abc"); x = r.read; x << "z"; r.string
    r = StringIO.new("abc"); r.freeze; r.read
  C
  hand 'pread', <<~'C'
    r = StringIO.new("abcdef"); r.pos = 1; [r.pread(2, 3), r.pos]
    StringIO.new("h\u00e9llo").pread(2, 1).encoding
    StringIO.new("abc").pread(2, 3)
    StringIO.new("abc").pread(0, 50)
    StringIO.new("abc").pread(-1, 0)
    StringIO.new("abc").pread(1, -1)
    StringIO.new("abc").pread(1)
  C
  hand 'sysread', <<~'C'
    r = StringIO.new("abc"); [r.sysread, (r.sysread rescue $!.class)]
    StringIO.new("").sysread(0)
    StringIO.new("").sysread(1)
    r = StringIO.new("abc"); b = +""; r.sysread(2, b); b
  C
  hand 'readpartial', <<~'C'
    r = StringIO.new("abc"); [r.readpartial(10), (r.readpartial(1) rescue $!.message)]
    r = StringIO.new("abc"); b = +"old"; r.readpartial(2, b).equal?(b)
    StringIO.new("abc").readpartial(-1)
  C
  hand 'read_nonblock', <<~'C'
    StringIO.new("").read_nonblock(1, exception: false)
    StringIO.new("").read_nonblock(1)
    r = StringIO.new("abc"); b = +"old"; r.read_nonblock(2, b, exception: false).equal?(b)
  C
  hand 'getc', <<~'C'
    r = StringIO.new("\u65e5a"); [r.getc, r.pos, r.getc, r.getc, r.pos]
    r = StringIO.new("\u65e5a"); r.pos = 1; [r.getc, r.pos, r.getc]
    r = StringIO.new("\u65e5".b); [r.getc, r.pos]
    StringIO.new("ab").getc.encoding
    r = StringIO.new("abc"); r.close_read; r.getc
  C
  hand 'getbyte', 'r = StringIO.new("\u00e9"); [r.getbyte, r.pos, r.getbyte, r.getbyte]'
  hand 'readchar', 'r = StringIO.new("\u00e9"); [r.readchar, (r.readchar rescue [$!.class, $!.message])]'
  hand 'readbyte', 'r = StringIO.new("a"); [r.readbyte, (r.readbyte rescue [$!.class, $!.message])]'
  hand 'gets', <<~'C'
    r = StringIO.new("a\nb"); [r.gets, $_, r.lineno, r.gets, $_, r.lineno, r.gets, $_, r.lineno]
    r = StringIO.new("one\ntwo\n\n\n\nthree\n\nfour"); [r.gets(""), r.pos, r.gets(""), r.pos, r.gets(""), r.gets("")]
    r = StringIO.new("\n\n\na\n\nb"); [r.gets(""), r.pos, r.lineno]
    r = StringIO.new("a\n\n\nb"); [r.gets("", chomp: true), r.pos, r.gets("", chomp: true)]
    r = StringIO.new("one\n\ntwo"); [r.gets("", 2), r.gets("", 9)]
    r = StringIO.new("a\nb\n"); [r.gets(nil), r.gets(nil), r.lineno]
    r = StringIO.new("a\nb\n"); r.gets(nil, chomp: true)
    r = StringIO.new("a\nb\n"); r.gets(nil, 3)
    r = StringIO.new("hello\nworld"); [r.gets(2), r.gets(2), r.gets(2), r.gets(2), r.lineno, r.pos]
    r = StringIO.new("h\u00e9llo"); [r.gets(2), r.pos, r.gets(1), r.pos]
    r = StringIO.new("\u65e5\u672c\u8a9e"); [r.gets(1), r.gets(4), r.gets(2), r.pos]
    r = StringIO.new("\u65e5\u672c".b); [r.gets(1), r.gets(4), r.pos]
    r = StringIO.new("abc"); [r.gets(0), r.pos, r.lineno]
    r = StringIO.new("abc\ndef"); [r.gets(-1), r.pos]
    r = StringIO.new("a,b,c"); [r.gets(","), r.gets(",", chomp: true), r.gets(",", 9)]
    r = StringIO.new("hello"); [r.gets("lo"), r.gets("lo")]
    r = StringIO.new("hello"); r.gets("l", 2)
    r = StringIO.new("hello"); r.gets("l", 3)
    r = StringIO.new("hello\n"); [r.gets(5, chomp: true), r.pos]
    r = StringIO.new("hello\n"); [r.gets(6, chomp: true), r.pos]
    r = StringIO.new("a\r\nb\r\n"); [r.gets(chomp: true), r.gets("\r\n"), r.gets]
    r = StringIO.new("a\nb"); begin; $/ = "b"; r.gets; ensure; $/ = "\n"; end
    r = StringIO.new("a\n\n\nb"); begin; $/ = ""; [r.gets, r.gets]; ensure; $/ = "\n"; end
    r = StringIO.new("axbxc"); begin; $/ = "x"; [r.gets(chomp: true), r.gets, r.readlines, r.lineno]; ensure; $/ = "\n"; end
    r = StringIO.new("a\nb"); begin; $/ = nil; r.gets; ensure; $/ = "\n"; end
    r = StringIO.new("a\nb\nc"); r.lineno = 10; r.gets; [r.lineno, $.]
    r = StringIO.new("a\nb"); while (line = r.gets); y << line; end; r.eof?
    r = StringIO.new("abc"); r.gets; r.gets; $_
    r = StringIO.new("abc"); r.pos = 9; [r.gets, r.pos]
    r = StringIO.new("abc"); r.close_read; r.gets
    r = StringIO.new("abc", "w"); r.gets
    r = StringIO.new("abc"); r.gets(1, 2)
    r = StringIO.new("abc"); r.gets("a", "b")
    r = StringIO.new("abc"); r.gets("a", 1, 2)
    r = StringIO.new("abc"); r.gets(:a)
    r = StringIO.new("abc"); r.gets(zork: 1)
    StringIO.new("h\u00e9\n").gets.encoding
    StringIO.new("h\u00e9\n".b).gets.encoding
  C
  hand 'readline', <<~'C'
    r = StringIO.new("a\n"); [r.readline, (r.readline rescue [$!.class, $!.message])]
    r = StringIO.new("a\nb"); r.readline; $_
    r = StringIO.new("a,b"); r.readline(",", chomp: true)
    r = StringIO.new("abc"); [r.readline(2), r.lineno]
  C
  hand 'readlines', <<~'C'
    r = StringIO.new("a\nb\nc"); [r.readlines, r.lineno, r.readlines, r.pos]
    r = StringIO.new("a\n\nb\n\n\nc"); r.readlines("")
    r = StringIO.new("abcde"); r.readlines(2)
    r = StringIO.new("abc"); r.readlines(0)
    r = StringIO.new("a\nb\n"); r.readlines(nil)
    r = StringIO.new("h\u00e9llo"); r.readlines(2)
    r = StringIO.new("a\nb"); r.gets; r.readlines; $_
  C
  hand 'each_line', <<~'C'
    r = StringIO.new("a\nb"); e = r.each_line; [e.class, e.next, r.pos, e.next, (e.next rescue $!.class)]
    r = StringIO.new("a\nb"); r.each_line.with_index(1).to_a
    r = StringIO.new("a\nb"); r.each_line(0) { }
    r = StringIO.new("a\nb"); r.each_line { |x| y << [x, r.lineno, r.pos] }
    r = StringIO.new("a\n\n\nb\n"); r.each_line("") { |x| y << x }
    r = StringIO.new("a\nb\nc"); r.each_line { |x| y << x; break x if x == "b\n" }
    r = StringIO.new("a\nb"); r.each_line { |x| y << x; r.write("Z") if y.size == 1 }
    r = StringIO.new("a\nb"); r.each_line(chomp: true).to_a
    r = StringIO.new("a\nb"); r.each_line.inspect
    r = StringIO.new("abc"); r.close_read; r.each_line { }
  C
  hand 'each', <<~'C'
    StringIO.new("b\na\n").sort
    StringIO.new("a\nb\n").map(&:chomp)
    StringIO.new("a\nb\n").to_a
    StringIO.new("a\nb\nc").each_slice(2).to_a
    StringIO.new("a\nb\n").each_with_index { |x, i| y << [x, i] }
    r = StringIO.new("a\nb\nc\n"); [r.first, r.pos, r.include?("c\n"), r.eof?]
    StringIO.new("a,b").each(",") { |x| y << x }
  C
  hand 'each_char', <<~'C'
    StringIO.new("a\u00e9\u65e5").each_char.to_a
    r = StringIO.new("abc"); r.each_char { |x| y << x; break if x == "b" }; r.pos
  C
  hand 'each_byte', <<~'C'
    StringIO.new("a\u00e9").each_byte.to_a
    r = StringIO.new("abc"); r.each_byte { |x| y << [x, r.pos] }
  C
  hand 'each_codepoint', <<~'C'
    StringIO.new("a\u00e9\u65e5").each_codepoint.to_a
    r = StringIO.new("a\xff"); r.each_codepoint { |x| y << x }
  C
  hand 'write', <<~'C'
    r = StringIO.new("hello"); [r.write("XY"), r.string, r.pos]
    r = StringIO.new("hello"); r.pos = 2; r.write("XY", 1, nil, :z)
    r = StringIO.new("abc"); r.pos = 6; r.write("x"); r.string
    r = StringIO.new("abc"); r.pos = 3; r.write("def"); [r.string, r.read, r.pos]
    r = StringIO.new("abc"); r.pos = 6; r.write(""); r.string
    r = StringIO.new("abc", "a"); r.write("x"); r.pos = 0; r.write("y"); [r.string, r.pos]
    r = StringIO.new("abc", "a+"); r.seek(1); [r.write("z"), r.pos, r.string, r.read]
    r = StringIO.new("h\u00e9llo"); r.pos = 1; r.write("e"); [r.string, r.string.valid_encoding?]
    r = StringIO.new("h\u00e9llo"); r.write("\u65e5"); r.string
    r = StringIO.new("abc".b); r.write("\u00e9"); [r.string, r.string.encoding]
    r = StringIO.new(+""); r.write("\xe9".dup.force_encoding("ISO-8859-1")); [r.string, r.pos]
    r = StringIO.new(+""); r.write("\xff".b); [r.string, r.string.encoding]
    s = +"abc"; i = StringIO.new(s); o = s.object_id; i.write("longer than before"); [s, s.object_id == o, i.string.equal?(s)]
    s = +"abc"; i = StringIO.new(s); s.freeze; i.write("x")
    r = StringIO.new("abc".freeze); r.write("")
    r = StringIO.new("abc"); r.close_write; r.write("x")
    r = StringIO.new("abc"); r.close; r.write("x")
    r = StringIO.new("abc"); r.write
    r = StringIO.new("abc"); r.write(ToS.new("conv"))
    r = StringIO.new("a\nb\n"); r.gets; r.write("X"); [r.gets, r.string]
    r = StringIO.new("abc").freeze; r.write("x")
    begin; o = $stdout; $stdout = StringIO.new; puts "a"; print "b"; $stdout.string; ensure; $stdout = o; end
  C
  hand '<<', <<~'C'
    r = StringIO.new; (r << "a" << 1 << nil << :b).equal?(r)
    r = StringIO.new; r << "a" << 1 << nil << :b; r.string
    r = StringIO.new("abc", "r"); r << "x"
  C
  hand 'print', <<~'C'
    r = StringIO.new; r.print("a", 1, nil, [2]); r.string
    r = StringIO.new; begin; $, = "-"; r.print("a", "b"); ensure; $, = nil; end; r.string
    r = StringIO.new; begin; $\ = "!"; r.print("a", "b"); r.print; r.puts("c"); r.write("d"); ensure; $\ = nil; end; r.string
    r = StringIO.new; $_ = "last"; r.print; r.string
    r = StringIO.new; StringIO.new("in\n").gets; r.print; r.string
  C
  hand 'puts', <<~'C'
    r = StringIO.new; r.puts; r.puts(nil); r.puts(""); r.puts("a\n"); r.puts("b", 1); r.string
    r = StringIO.new; r.puts([]); r.string
    r = StringIO.new; r.puts([1, [2, [nil, "x\n"]]]); r.string
    r = StringIO.new; a = [1]; a << a; r.puts(a); r.string
    r = StringIO.new; begin; $, = "-"; $/ = "x"; r.puts("a", "b"); ensure; $, = nil; $/ = "\n"; end; r.string
    r = StringIO.new("abcdef"); r.puts("x"); r.string
    r = StringIO.new("abc"); r.close_write; r.puts("x")
    r = StringIO.new; def r.write(*a); string << a.inspect; 1; end; r.puts("a"); r.print("b", "c"); r << "d"; r.string
  C
  hand 'printf', <<~'C'
    r = StringIO.new; r.printf("%03d|%s", 7, "x"); r.string
    r = StringIO.new; r.printf; r.string
    r = StringIO.new("abc", "r"); r.printf("x")
  C
  hand 'putc', <<~'C'
    r = StringIO.new; [r.putc("xyz"), r.putc(65), r.putc(256 + 66), r.string]
    r = StringIO.new; r.putc("\u65e5x"); r.string
    r = StringIO.new; r.putc(nil)
  C
  hand 'syswrite', 'r = StringIO.new("abc", "r"); r.syswrite("x")'
  hand 'write_nonblock', 'r = StringIO.new("abc", "r"); r.write_nonblock("x", exception: false)'
  hand 'truncate', <<~'C'
    r = StringIO.new("abcdef"); r.pos = 5; [r.truncate(2), r.string, r.pos, r.eof?]
    r = StringIO.new("abc"); r.truncate(6); r.string
    r = StringIO.new("abc"); r.truncate(-1)
    r = StringIO.new("abc", "r"); r.truncate(1)
    r = StringIO.new("h\u00e9"); r.truncate(2); r.string.valid_encoding?
    s = +"abc"; i = StringIO.new(s); i.truncate(0); [s, i.string.equal?(s)]
  C
  hand 'pos=', <<~'C'
    r = StringIO.new("abc"); r.pos = 10; [r.pos, r.eof?, r.string]
    r = StringIO.new("abc"); r.pos = -1
    r = StringIO.new("a\nb\n"); r.gets; r.pos = 0; r.lineno
    r = StringIO.new("abc"); r.close; r.pos = 1; r.pos
  C
  hand 'seek', <<~'C'
    r = StringIO.new("abcdef"); [r.seek(2), r.pos, r.seek(1, IO::SEEK_CUR), r.pos, r.seek(-1, IO::SEEK_END), r.pos]
    r = StringIO.new("abc"); r.seek(-1)
    r = StringIO.new("abc"); r.seek(-4, IO::SEEK_END)
    r = StringIO.new("abc"); r.pos = 1; r.seek(-2, IO::SEEK_CUR)
    r = StringIO.new("abc"); r.seek(0, 9)
    r = StringIO.new("abc"); r.seek(5, IO::SEEK_END); [r.pos, r.read, r.read(1)]
    r = StringIO.new("abc"); r.close; r.seek(1)
    r = StringIO.new("abc"); r.close_read; r.seek(1)
  C
  hand 'rewind', <<~'C'
    r = StringIO.new("a\nb"); r.gets; r.gets; [r.lineno, r.rewind, r.pos, r.lineno, r.gets]
    r = StringIO.new("abc"); r.close; r.rewind
  C
  hand 'eof?', <<~'C'
    r = StringIO.new("abc", "w"); r.eof?
    r = StringIO.new("abc"); r.close; r.eof?
    r = StringIO.new("abc"); r.read(3); r.eof?
  C
  hand 'eof', 'r = StringIO.new("abc"); r.close_read; r.eof'
  hand 'string', <<~'C'
    r = StringIO.new("abc"); r.close; r.string
    r = StringIO.new("abc"); r.string << "def"; r.read
    r = StringIO.new("abc"); r.string.equal?(r.string)
  C
  hand 'string=', <<~'C'
    r = StringIO.new("a\nb"); r.gets; r.string = "new"; [r.pos, r.lineno, r.read]
    r = StringIO.new("abc", "r"); r.string = +"new"; r.write("X"); r.string
    r = StringIO.new("abc"); r.string = "new".freeze; r.write("X")
    s = +"new"; i = StringIO.new("abc"); i.string = s; i.write("X"); s
    r = StringIO.new("abc"); r.string = nil
    r = StringIO.new("abc"); r.close; r.string = "new"; [r.closed?, r.string]
  C
  hand 'reopen', <<~'C'
    r = StringIO.new("a\nb"); r.gets; x = r.reopen("new"); [x.equal?(r), r.pos, r.lineno, r.read]
    r = StringIO.new("abc"); r.reopen(+"new", "a"); r.write("X"); r.string
    r = StringIO.new("abc"); o = StringIO.new("other"); o.read(2); r.reopen(o); [r.read, o.pos]
    r = StringIO.new("abc"); r.close; r.reopen("new"); [r.closed?, r.read]
    r = StringIO.new("abc"); r.reopen("new", "r"); r.write("x")
    r = StringIO.new("abc"); r.reopen(5)
  C
  hand 'close', <<~'C'
    r = StringIO.new("abc"); [r.close, r.close, r.closed?]
    r = StringIO.new("abc"); r.close; r.gets
    r = StringIO.new("abc"); r.close; [r.pos, r.lineno, r.size, r.string, r.sync, r.external_encoding]
  C
  hand 'close_read', <<~'C'
    r = StringIO.new("abc"); r.close_read; [r.closed?, r.closed_read?, r.closed_write?, r.write("x")]
    r = StringIO.new("abc", "w"); r.close_read
    r = StringIO.new("abc"); r.close_read; r.close_read
  C
  hand 'close_write', <<~'C'
    r = StringIO.new("abc"); r.close_write; [r.closed?, r.closed_read?, r.closed_write?, r.read]
    r = StringIO.new("abc", "r"); r.close_write
    r = StringIO.new("abc"); r.close_read; r.close_write; r.closed?
  C
  hand 'size', <<~'C'
    StringIO.new("h\u00e9").size
    r = StringIO.new("abc"); r.write("longer"); r.size
    StringIO.new(nil).size
  C
  hand 'lineno=', <<~'C'
    r = StringIO.new("a\nb"); r.lineno = 5; r.gets; r.lineno
    r = StringIO.new("a\nb"); r.lineno = 5; r.rewind; r.lineno
  C
  hand 'binmode', <<~'C'
    r = StringIO.new("h\u00e9"); [r.binmode.equal?(r), r.external_encoding, r.read.encoding]
    r = StringIO.new("h\u00e9", "r"); r.binmode; r.external_encoding
  C
  hand 'set_encoding', <<~'C'
    r = StringIO.new("h\u00e9"); r.set_encoding("binary"); [r.external_encoding, r.string.encoding, r.read]
    r = StringIO.new("h\u00e9"); r.set_encoding(nil); [r.external_encoding, r.read.encoding]
    r = StringIO.new("h\u00e9".b); r.set_encoding(Encoding::UTF_8); [r.getc, r.getc, r.string.encoding]
    r = StringIO.new("abc".freeze); r.set_encoding("binary"); [r.string.encoding, r.read.encoding]
    r = StringIO.new("abc"); r.set_encoding("nope")
    r = StringIO.new("abc"); r.set_encoding("utf-8:binary"); [r.external_encoding, r.internal_encoding]
  C
  hand 'set_encoding_by_bom', <<~'C'
    r = StringIO.new("\xEF\xBB\xBFabc".b); [r.set_encoding_by_bom, r.pos, r.read]
    r = StringIO.new("\xFF\xFEa\0".b); [r.set_encoding_by_bom, r.pos]
    r = StringIO.new("\xFE\xFF\0a".b); [r.set_encoding_by_bom, r.pos]
    r = StringIO.new("abc"); [r.set_encoding_by_bom, r.pos, r.external_encoding]
    r = StringIO.new(""); r.set_encoding_by_bom
  C
  hand 'ungetc', <<~'C'
    r = StringIO.new("abc"); [r.ungetc("x"), r.string, r.pos, r.read]
    r = StringIO.new("abc"); c = r.getc; r.ungetc(c); [r.string, r.pos]
    r = StringIO.new("abc"); r.getc; r.ungetc("X"); [r.string, r.pos]
    r = StringIO.new("abcdef"); r.pos = 1; r.ungetc("WXYZ"); [r.string, r.pos]
    r = StringIO.new("abcdef"); r.pos = 4; r.ungetc("XY"); [r.string, r.pos]
    r = StringIO.new("a\u65e5"); r.getc; r.getc; r.ungetc("\u672c"); [r.string, r.pos, r.getc]
    r = StringIO.new("abc"); r.ungetc("\u65e5\u672c"); [r.getc, r.pos]
    r = StringIO.new("abc"); r.ungetc(0x65e5); r.string
    r = StringIO.new("abc"); r.pos = 6; r.ungetc("x"); [r.string, r.pos]
    r = StringIO.new("abc"); r.ungetc(nil); r.string
    r = StringIO.new("abc".freeze); r.ungetc("x")
    r = StringIO.new("abc"); r.close_read; r.ungetc("x")
    r = StringIO.new("abc", "w"); r.ungetc("x")
  C
  hand 'ungetbyte', <<~'C'
    r = StringIO.new("abc"); r.getbyte; [r.ungetbyte(0x41), r.string, r.pos]
    r = StringIO.new("abc"); r.ungetbyte(0x141); r.string
    r = StringIO.new("abc"); r.ungetbyte("xyz"); [r.string, r.pos]
    r = StringIO.new("\u00e9"); r.getc; r.ungetbyte(0xa9); [r.pos, r.string.valid_encoding?]
    r = StringIO.new("abc"); r.ungetbyte(nil); r.string
  C
  hand 'fcntl', 'StringIO.new("").fcntl(1, 2)'
  hand 'sync=', 'r = StringIO.new; r.sync = false; r.sync'
  # it raises half way, and what it leaves behind is an accident
  across 'reopen', 'r = StringIO.new("abc"); r.reopen("new".freeze, "w")'
  across 'write', 'r = StringIO.new(+""); r.write("\u00e9".encode("UTF-16LE")); r.string'
  across 'gets', 'r = StringIO.new("a\0\n\0b\0".dup.force_encoding("UTF-16LE")); [r.gets(nil), r.pos]'
end
