ClassSpec.find('StringIO').usual <<~'C'
  .new initialize;; StringIO.new;; StringIO.new("abc");; StringIO.new("abc", "r");; StringIO.new(+"abc", "a");; StringIO.new("abc", "r+").read
  .open;; StringIO.open("abc") { |i| i.read };; StringIO.open("abc").read;; StringIO.open("a\nb") { |i| i.each_line { |l| y << l } };; StringIO.open("abc", "r") { |i| i.getc }
  initialize_copy;; r = StringIO.new("abc"); r.dup;; r = StringIO.new("abc"); r.dup.read;; r = StringIO.new("abc"); r.send(:initialize_copy, StringIO.new("xyz"))
  read;; r = StringIO.new("hello"); r.read;; r = StringIO.new("hello"); r.read(2);; r = StringIO.new("hello"); r.read(2); r.read;; r = StringIO.new(""); r.read;; r = StringIO.new(""); r.read(1);; r = StringIO.new("hello"); r.read(99)
  sysread readpartial read_nonblock;; r = StringIO.new("hello"); r.NAME(2);; r = StringIO.new("hello"); r.NAME(99);; r = StringIO.new(""); r.NAME(1)
  pread;; r = StringIO.new("hello"); r.pread(2, 1);; r = StringIO.new("hello"); r.pread(9, 3);; r = StringIO.new("hello"); r.pread(1, 9)
  getc getbyte readchar readbyte;; r = StringIO.new("ab"); r.NAME;; r = StringIO.new("ab"); [r.NAME, r.NAME];; r = StringIO.new(""); r.NAME
  gets readline;; r = StringIO.new("a\nb\n"); r.NAME;; r = StringIO.new("a\nb"); [r.NAME, r.NAME];; r = StringIO.new("a\nb"); r.NAME(chomp: true);; r = StringIO.new("a,b"); r.NAME(",");; r = StringIO.new("hello"); r.NAME(2);; r = StringIO.new(""); r.NAME;; r = StringIO.new("a\nb"); r.NAME(nil)
  readlines;; r = StringIO.new("a\nb\n"); r.NAME;; r = StringIO.new("a\nb"); r.NAME(chomp: true);; r = StringIO.new(""); r.NAME;; r = StringIO.new("a,b"); r.NAME(",")
  each each_line;; r = StringIO.new("a\nb\n"); r.NAME { |x| y << x };; r = StringIO.new("a\nb"); r.NAME.to_a;; r = StringIO.new(""); r.NAME { |x| y << x };; r = StringIO.new("a\nb"); r.NAME(chomp: true) { |x| y << x }
  each_byte each_char each_codepoint;; r = StringIO.new("abc"); r.NAME { |x| y << x };; r = StringIO.new("abc"); r.NAME.to_a;; r = StringIO.new(""); r.NAME { |x| y << x }
  write syswrite write_nonblock;; r = StringIO.new; r.NAME("abc");; r = StringIO.new; r.NAME("abc"); r.NAME("d"); r.string;; r = StringIO.new("hello"); r.NAME("J");; r = StringIO.new; r.NAME(12)
  <<;; r = StringIO.new; r << "abc";; r = StringIO.new; r << "a" << "b"; r.string;; r = StringIO.new; r << 5
  print;; r = StringIO.new; r.print("abc");; r = StringIO.new; r.print("a", "b", 1);; r = StringIO.new; r.print(nil)
  puts;; r = StringIO.new; r.puts("abc");; r = StringIO.new; r.puts("a", "b");; r = StringIO.new; r.puts;; r = StringIO.new; r.puts([1, 2]);; r = StringIO.new; r.puts("a\n")
  printf;; r = StringIO.new; r.printf("%d-%s", 1, "a");; r = StringIO.new; r.printf("abc");; r = StringIO.new; r.printf("%.2f", 1.5)
  putc;; r = StringIO.new; r.putc("a");; r = StringIO.new; r.putc(65);; r = StringIO.new; r.putc("abc")
  truncate;; r = StringIO.new("hello"); r.truncate(2);; r = StringIO.new("hello"); r.truncate(0);; r = StringIO.new("ab"); r.truncate(4)
  pos tell;; r = StringIO.new("hello"); r.NAME;; r = StringIO.new("hello"); r.read(2); r.NAME;; r = StringIO.new; r.write("abc"); r.NAME
  pos=;; r = StringIO.new("hello"); r.pos = 2;; r = StringIO.new("hello"); r.pos = 2; r.read;; r = StringIO.new("hello"); r.pos = -1
  seek;; r = StringIO.new("hello"); r.seek(2);; r = StringIO.new("hello"); r.seek(-2, IO::SEEK_END); r.read;; r = StringIO.new("hello"); r.seek(1); r.seek(1, IO::SEEK_CUR); r.read
  rewind;; r = StringIO.new("hello"); r.read; r.rewind;; r = StringIO.new("hello"); r.read; r.rewind; r.read;; r = StringIO.new; r.puts("a"); r.rewind; r.gets
  eof eof?;; r = StringIO.new("a"); r.NAME;; r = StringIO.new("a"); r.read; r.NAME;; r = StringIO.new(""); r.NAME
  string;; r = StringIO.new("abc"); r.string;; r = StringIO.new; r.string;; r = StringIO.new; r.puts("a"); r.string
  string=;; r = StringIO.new("abc"); r.string = "xyz";; r = StringIO.new("abc"); r.read; r.string = "xyz"; r.read;; r = StringIO.new("abc"); r.string = 5
  reopen;; r = StringIO.new("abc"); r.reopen("xyz");; r = StringIO.new("abc"); r.reopen("xyz"); r.read;; r = StringIO.new("abc"); r.reopen(StringIO.new("xyz"))
  close close_read close_write;; r = StringIO.new("abc"); r.NAME;; r = StringIO.new("abc"); r.NAME; r.closed?;; r = StringIO.new("abc"); r.NAME; r.string
  closed? closed_read? closed_write?;; r = StringIO.new("abc"); r.NAME;; r = StringIO.new("abc"); r.close; r.NAME;; r = StringIO.new("abc"); r.close_read; r.NAME;; r = StringIO.new("abc"); r.close_write; r.NAME
  size length;; r = StringIO.new("abc"); r.NAME;; r = StringIO.new; r.NAME;; r = StringIO.new("abc"); r.read; r.NAME
  lineno;; r = StringIO.new("a\nb"); r.lineno;; r = StringIO.new("a\nb"); r.gets; r.lineno;; r = StringIO.new("a\nb"); r.each_line { }; r.lineno
  lineno=;; r = StringIO.new("a\nb"); r.lineno = 5;; r = StringIO.new("a\nb"); r.lineno = 5; r.gets; r.lineno
  sync isatty tty? fileno pid internal_encoding fsync flush;; r = StringIO.new("abc"); r.NAME;; r = StringIO.new; r.NAME;; r = StringIO.new("abc"); r.close; r.NAME
  sync=;; r = StringIO.new; r.sync = true;; r = StringIO.new; r.sync = false
  fcntl;; r = StringIO.new("abc"); r.fcntl;; r = StringIO.new("abc"); r.fcntl(1)
  binmode;; r = StringIO.new("abc"); r.binmode;; r = StringIO.new("abc"); r.binmode.read
  external_encoding;; r = StringIO.new("abc"); r.external_encoding;; r = StringIO.new("abc".b); r.external_encoding;; r = StringIO.new("abc", "rb"); r.external_encoding
  set_encoding;; r = StringIO.new("abc"); r.set_encoding("UTF-8");; r = StringIO.new("abc"); r.set_encoding(Encoding::BINARY); r.read.encoding;; r = StringIO.new("abc"); r.set_encoding(nil)
  set_encoding_by_bom;; r = StringIO.new("abc"); r.set_encoding_by_bom;; r = StringIO.new("\xEF\xBB\xBFabc"); r.set_encoding_by_bom; r.read
  ungetc;; r = StringIO.new("abc"); r.getc; r.ungetc("a");; r = StringIO.new("abc"); r.getc; r.ungetc("a"); r.read;; r = StringIO.new("abc"); r.ungetc("x"); r.getc
  ungetbyte;; r = StringIO.new("abc"); r.getbyte; r.ungetbyte(97);; r = StringIO.new("abc"); r.getbyte; r.ungetbyte(97); r.read;; r = StringIO.new("abc"); r.ungetbyte(120); r.getbyte
C
