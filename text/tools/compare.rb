# Compares expected and actual output line by line and prints counts per operation.
# The disagreements go to DIR/disagreements as input, expected and actual lines.
dir = ARGV.fetch(0)
files = %w[input expected actual].map { File.open(File.join(dir, _1), "rb") }
totals = Hash.new { |h, k| h[k] = [0, 0] }
counts = [0, 0, 0]
File.open(File.join(dir, "disagreements"), "wb") do |log|
  loop do
    line, expected, actual = lines = files.map { _1.gets("\n", chomp: true) }
    lines.each_with_index { |l, i| counts[i] += 1 if l }
    break unless lines.any?
    next unless line
    op, name = line.split(" ", 3)
    key = %w[iop iun iround fun fop fround scase scaseb snorm snormq].include?(op) ? "#{op} #{name}" : op.to_s
    totals[key][0] += 1
    next if expected == actual
    totals[key][1] += 1
    log.puts line, "  expected #{expected}", "  actual   #{actual}"
  end
end
puts "line counts differ: input #{counts[0]}, expected #{counts[1]}, actual #{counts[2]}" if counts.uniq.size > 1
totals.sort.each { |op, (cases, bad)| printf("%-18s %8d cases  %8d agree  %s\n", op, cases, cases - bad, bad.zero? ? "" : "#{bad} DISAGREE") }
all = totals.values.sum(&:first)
bad = totals.values.sum(&:last)
printf("%-18s %8d cases  %8d agree  %.4f%%\n", "total", all, all - bad, all.zero? ? 0 : 100.0 * (all - bad) / all)
