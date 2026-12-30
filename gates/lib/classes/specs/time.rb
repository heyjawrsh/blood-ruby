# Never the clock and never the machine's zone: both sides run with the TZ in ClassGate::ENVIRONMENT.
ClassSpec.define 'Time' do
  many 'strftime', 'initialize', 'inspect', '.at', '.local'
  helper 'Zone', 'class Zone; def initialize(h); @h = h; end; def utc_to_local(t); t + @h * 3600; end; def local_to_utc(t); t - @h * 3600; end; def name; "Gate/Zone"; end; ' \
                 'def abbr(t); "GZT"; end; def dst?(t); false; end; def inspect; "Zone(#{@h})"; end; end'
  helper 'HalfZone', 'class HalfZone; def utc_to_local(t); t + 1800; end; def inspect; "HalfZone"; end; end'
  helper 'SubTime', 'class SubTime < Time; end'

  kind('offset') { chance(0.8) ? pick(['"+09:00"', '"-03:30"', '"UTC"', '"Z"', '"A"', '"M"', '"+0530"', '"-08"', '"+01:02:03"', '3600', '-12600', '0', '"+00:00"', '"-00:00"']) : pick(['nil', '"bogus"', '"+25:00"', '"EST"', '"J"', '86400', '-86400', '"+9:00"', 'Zone.new(2)', 'HalfZone.new', '3600.5', '3601r', ':utc', 'Object.new', '"+09:60"']) }
  kind('year') { chance(0.9) ? pick([rng.rand(1900..2100), rng.rand(1..3000), 2000, 2024, 1969, 1970, 2038, 1582, 0, -1, 99, 10_000, '"2000"', 2006, 2007]).to_s : pick(['nil', '"x"', '2000.9', 'ToInt.new(2001)', ':a', '10**12']) }
  kind('mon') { chance(0.88) ? rng.rand(1..12).to_s : pick(['nil', '0', '13', '"jan"', '"Dec"', '"3"', '"foo"', '1.5', 'ToInt.new(2)', '-1']) }
  kind('mday') { chance(0.9) ? rng.rand(1..31).to_s : pick(['nil', '0', '32', '"7"', '31', '1.9', '"x"']) }
  kind('hour') { chance(0.9) ? rng.rand(0..23).to_s : pick(['nil', '24', '25', '-1', '"05"', '2']) }
  kind('min') { chance(0.9) ? rng.rand(0..59).to_s : pick(['nil', '60', '-1', '"08"']) }
  kind('sec') { chance(0.8) ? rng.rand(0..59).to_s : pick(['60', '61', '59.5', '1.25r', '0.1', '(1/3r)', 'nil', '-1', '"30"', '59.999999999r']) }
  kind('usec') { pick(%w[0 1 999999 500000 0.5 1.5r 1000000 -1 nil 123456]) }
  kind('unit') { chance(0.85) ? pick(%w[:millisecond :usec :microsecond :nsec :nanosecond]) : pick(%w[:second "usec" nil :hour]) }
  kind('epoch') do
    chance(0.85) ? pick([rng.rand(0..2_000_000_000), "(#{rng.rand(-3_000_000_000..0)})", "#{rng.rand(0..10**9)}.#{rng.rand(1..999)}r", "#{rng.rand(0..10**9)}.5", '0', '-1', '2**31', '2**33', '1.1', '(1/3r)',
                         '1710054000', '1710053999', '1730613600', '1730610000', '10**11', '-10**11']).to_s : pick(['nil', '"1"', '2**64', 'ToInt.new(5)', '1i', 'Float::NAN', 'Float::INFINITY', ':a', 'Time.at(7)', 'ToR.new(5r)'])
  end
  kind('delta') { chance(0.82) ? pick(['1', '-1', '0', '86400', '3600', '-7200', '0.5', '0.1', '1/3r', '1e-9', '10**9', '-10**10', rng.rand(-10**6..10**6).then { it.negative? ? "(#{it})" : it.to_s }, '1.5r', '2**40']).then { it.include?('/') ? "(#{it})" : it } : pick(['nil', '"1"', '1i', 'Float::NAN', 'Float::INFINITY', 'ToInt.new(3)', 'ToR.new(2r)', ':a', '[]']) }
  kind('time') do
    ymd = -> { "#{pick([rng.rand(1900..2099), rng.rand(1..9999), 2024, 2000])}, #{rng.rand(1..12)}, #{rng.rand(1..28)}" }
    hms = -> { "#{rng.rand(0..23)}, #{rng.rand(0..59)}, #{pick([rng.rand(0..59).to_s, "#{rng.rand(0..59)}.#{rng.rand(1..999_999)}r", '0'])}" }
    case rng.rand
    when 0..0.3 then "Time.utc(#{ymd[]}, #{hms[]})"
    when 0.3..0.45 then "Time.new(#{ymd[]}, #{hms[]}, #{pick(['"+09:00"', '"-03:30"', '3600', '"UTC"', '"+01:02:03"', '"Z"'])})"
    when 0.45..0.6 then "Time.local(#{ymd[]}, #{hms[]})"
    when 0.6..0.7 then "Time.at(#{rng.rand(-10**9..2 * 10**9)}#{pick(['', ', in: "+05:30"', ', in: "UTC"', ', 123456789, :nsec', ', 5, :millisecond'])})"
    else pick(['Time.at(0)', 'Time.at(0).utc', 'Time.utc(2024, 2, 29, 12, 34, 56.789r)', 'Time.local(2024, 3, 10, 2, 30)', 'Time.local(2024, 3, 10, 1, 59, 59)', 'Time.local(2024, 11, 3, 1, 30)', 'Time.local(2024, 7, 1)',
               'Time.local(1950, 7, 1)', 'Time.local(2006, 3, 20)', 'Time.local(2007, 3, 20)', 'Time.utc(1969, 12, 31, 23, 59, 59)', 'Time.utc(2000, 1, 1)', 'Time.utc(1999, 12, 31)', 'Time.utc(2023, 1, 1)',
               'Time.utc(-1, 1, 1)', 'Time.utc(12345, 6, 7)', 'Time.at(1.1)', 'Time.at(1, 1/3r)', 'Time.new(2024, 1, 1, in: Zone.new(2))', 'SubTime.utc(2001, 2, 3)', 'Time.utc(2020, 12, 31)', 'Time.local(1883, 11, 18, 12)',
               'Time.at(2**33)', 'Time.at(-2**40).utc', 'Time.utc(2015, 6, 30, 23, 59, 60)', 'Time.new(2000, 1, 1, 0, 0, 0, "A")']) end
  end
  recv { value('time') }
  kind('other') { chance(0.8) ? value('time') : pick(['nil', '1', '"2000"', 'Object.new', '0.0', 'Cmp.new(1)', '[]', 'Time']) }
  kind('minus') { chance(0.5) ? value('time') : value('delta') }
  kind('places') { chance(0.85) ? pick(%w[0 1 2 3 6 9 0 3]) : pick(%w[-1 nil 1.5 ToInt.new(2) 20 "3" 2**64]) }
  kind('keys') { chance(0.85) ? pick(['nil', '[:year]', '[:year, :month, :day]', '[:zone, :subsec, :dst]', '[:hour, :min, :sec, :wday, :yday]', '[]', '[:zork]', '[:year, :zork]']) : k_any }
  kind('string') do
    d = "#{format('%04d', rng.rand(1..3000))}-#{format('%02d', rng.rand(1..12))}-#{format('%02d', rng.rand(1..28))}"
    t = format('%02d:%02d:%02d', rng.rand(0..23), rng.rand(0..59), rng.rand(0..59))
    chance(0.6) ? pick(["#{d} #{t}", "#{d}T#{t}Z", "#{d} #{t} +09:00", "#{d} #{t}.#{rng.rand(1..10**6)}", "#{d} #{t} UTC", "#{d}T#{t}-0330"]).then { quote(it) } :
      pick(['"2000"', '"2000-01"', '"2000-01-02"', '"2000-13-01 00:00:00"', '"2000-01-02 25:00:00"', '"2000-01-02 03:04"', '"2000-01-02 03:04:05 junk"', '"2000-1-2 03:04:05"', '" 2000-01-02 03:04:05"', '""',
            '"2000-01-32 00:00:00"', '"2000-02-30 00:00:00"', '"2000-01-02 03:04:60"', '"2000-01-02 03:04:05."', '"2000-01-02 03:04:05 +25:00"', '"x"', '"12345-01-02 03:04:05"', '"2000-01-02 24:00:00"', '"2000-01-02\n"'])
  end
  directives = %w[Y C y m B b h d e j H k I l P p M S L N z Z A a u w G g V U W s n t % c D F v x X r R T +].freeze
  kind('format') do
    next pick(['""', '"plain"', '"%"', '"%Q"', '"%5"', '"%:"', '"%E"', '"%Ey %Od"', '"%-"', '"\u00e9%Y"', '"%Y\0%m"', '"%::::z"', '"%3"', 'nil', '3', 'ToStr.new("%Y")', ':a', '"%Y".dup.force_encoding("US-ASCII")', '"%1000d"', '"%:z %::z %:::z"']) if chance(0.16)
    quote(Array.new(rng.rand(1..4)) do
      dir = pick(directives)
      flags = chance(0.35) ? pick(%w[- 0 ^ # _ -^ 0^ :]) : ''
      flags = '' if flags == ':' && dir != 'z'
      "%#{flags}#{rng.rand(1..12) if chance(0.25)}#{dir}#{pick(['', ' ', '-', ' at '])}"
    end.join)
  end

  sigs <<~S
    .at: @2 epoch | epoch usec | epoch usec unit | epoch in:offset | epoch usec unit in:offset
    .utc .gm: @3 year mon mday hour min sec | year mon | year | year mon mday hour min sec usec | sec min hour mday mon year =0 =0 =false =nil
    .local .mktime: @3 year mon mday hour min sec | year mon | year | year mon mday hour min sec usec | sec min hour mday mon year =0 =0 =true =nil
    + : delta
    - : minus
    <=> eql?: other
    asctime ctime day mday mon month year hour min sec nsec tv_nsec usec tv_usec subsec wday yday zone hash:
    ceil floor round: | places
    dst? isdst gmt? utc? gmt_offset gmtoff utc_offset inspect to_s to_a to_f to_i tv_sec to_r utc gmtime getutc getgm:
    sunday? monday? tuesday? wednesday? thursday? friday? saturday?:
    getlocal localtime: | offset | offset
    deconstruct_keys: keys
    iso8601 xmlschema: | places
    strftime: format
    initialize: @2 year mon mday hour min sec | @2 year mon mday hour min sec offset | year mon mday hour min sec in:offset | year mon | @3 string | string in:offset | string precision:places
    initialize_copy: other
    _dump:
  S
  shape 'hash'

  # the clock: that it is one, not what it says
  only_by_hand '.now'
  hand '.now', <<~C
    Time.now.class
    Time.now > Time.utc(2025)
    Time.now(in: "+09:00").utc_offset
    Time.now(in: "UTC").utc?
    Time.now(in: "bogus")
    Time.now(in: nil).utc?
    a = Time.now; b = Time.now; b >= a
    SubTime.now.class
    Time.now(1)
    (Time.new - Time.now).abs < 60
  C
  hand 'hash', <<~C
    Time.at(5).hash == Time.at(5).hash
    Time.at(5).hash == Time.at(5).utc.hash
    Time.at(5).hash == Time.at(6).hash
    {Time.at(5) => 1}[Time.at(5)]
  C
  across '_dump', <<~C
    Marshal.load(Marshal.dump(Time.utc(2024, 2, 29, 1, 2, 3.5r)))
    Marshal.load(Marshal.dump(Time.new(2024, 2, 29, 1, 2, 3, "+09:00")))
    Marshal.dump(Time.utc(2024, 2, 29, 1, 2, 3.5r))
  C
  hand 'initialize_copy', <<~C
    r = Time.utc(2024, 7, 1); r.dup
    r = SubTime.at(5); r.clone.class
    r = Time.local(2024, 7, 1); d = r.dup; d.utc; [r, d]
    r = Time.at(1); r.dup.equal?(r)
    r = Time.at(1).freeze; r.dup.frozen?
    r = Time.at(1).freeze; r.clone.frozen?
  C
  hand 'inspect', <<~'C'
    Time.at(0, 1/3r).utc.inspect
    Time.utc(2000, 1, 1, 0, 0, 1.1).inspect
    Time.utc(2000, 1, 1, 0, 0, 1.1r).inspect
    Time.new(2000, 1, 1, in: Zone.new(2)).inspect
  C
  hand 'localtime', <<~C
    r = Time.utc(2024, 7, 1); r.localtime
    r = Time.utc(2024, 7, 1); r.localtime("+09:00"); r
    r = Time.utc(2024, 7, 1).freeze; r.localtime
    r = Time.utc(2024, 7, 1); r.localtime(Zone.new(3)).zone
  C
  hand 'utc', <<~'C'
    r = Time.local(2024, 7, 1); r.utc; r
    r = Time.local(2024, 7, 1).freeze; r.utc
  C
  hand 'zone', <<~'C'
    Time.new(2000, 1, 1, in: Zone.new(2)).zone
    Time.local(2000).zone
    Time.local(2000, 7).zone
    Time.new(2000, 1, 1, in: "A").zone
  C
  hand '<=>', <<~'C'
    Time.at(1) <=> Time.at(1.5r)
    Time.at(1) == Time.at(1).utc
    Time.at(1) == 1
    Time.at(1) < 5
    Time.at(1).between?(Time.at(0), Time.at(2))
    Time.at(5).clamp(Time.at(0), Time.at(2)).utc
  C
  hand 'initialize', <<~C
    Time.new(2024, 12, 25, in: "+09:00")
    Time.new(2024, 12, 25, 0, 0, 0, "+09:00", in: "+08:00")
    Time.new("2024-12-25 00:56:17 +0900")
    Time.new("2024-12-25 00:56:17", in: "-05:00")
    Time.new("2024-12-25 00:56:17.123456789123", precision: 3).subsec
    Time.new("2024-12-25 00:56:17.123456789123").subsec
    Time.new("2024", "12", "25")
    Time.new(2024, 2, 30)
    Time.new(2023, 2, 29)
    Time.new(2023, 4, 31)
    SubTime.new(2000).class
    case Time.utc(2024, 5, 6); in {year:, month: 5 => m}; [year, m]; end
  C
end
