# Compares expected and actual output line by line and prints counts per operation.
# The disagreements go to DIR/disagreements as input, expected and actual lines.
dir = ARGV.fetch(0)
input, expected, actual = %w[input expected actual].map { File.binread(File.join(dir, _1)).split("\n", -1)[..-2] }
puts "line counts differ: input #{input.size}, expected #{expected.size}, actual #{actual.size}" if [expected.size, actual.size].uniq != [input.size]
totals = Hash.new { |h, k| h[k] = [0, 0] }
File.open(File.join(dir, "disagreements"), "wb") do |log|
  input.each_with_index do |line, i|
    op, name = line.split(" ", 3)
    key = %w[iop iun iround fun fop fround scase scaseb].include?(op) ? "#{op} #{name}" : op.to_s
    totals[key][0] += 1
    next if expected[i] == actual[i]
    totals[key][1] += 1
    log.puts line, "  expected #{expected[i]}", "  actual   #{actual[i]}"
  end
end
totals.sort.each { |op, (cases, bad)| printf("%-18s %8d cases  %8d agree  %s\n", op, cases, cases - bad, bad.zero? ? "" : "#{bad} DISAGREE") }
all = totals.values.sum(&:first)
bad = totals.values.sum(&:last)
printf("%-18s %8d cases  %8d agree  %.4f%%\n", "total", all, all - bad, all.zero? ? 0 : 100.0 * (all - bad) / all)
