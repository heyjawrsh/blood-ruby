# status is an exit code, a signal name such as "SEGV", "timeout" or "output-limit"
Ran = Struct.new(:out, :status, :err)

module Runner
  CRASH = %w[SEGV BUS ABRT ILL TRAP FPE SYS].freeze
  TRAP = 101 # what a Blood program exits with when it traps
  LIMIT = 32 << 20
  REF_TIMEOUT = 60.0

  module_function

  def now = Process.clock_gettime(Process::CLOCK_MONOTONIC)

  # Both sides get this environment and nothing else, so BIN learns nothing about the reference from it.
  def env(dir)
    { 'PATH' => '/usr/bin:/bin', 'HOME' => dir, 'TMPDIR' => dir, 'LANG' => 'en_US.UTF-8', 'SHELL' => '/bin/sh', 'USER' => 'gate' }
  end

  def run(cmd, dir:, timeout:, env: {})
    out, err, over = ''.b, ''.b, false
    or_, ow = IO.pipe
    er, ew = IO.pipe
    pid = spawn(self.env(dir).merge(env), [cmd[0], cmd[0]], *cmd.drop(1),
                chdir: dir, in: File::NULL, out: ow, err: ew, pgroup: true, unsetenv_others: true)
    [ow, ew].each(&:close)
    readers = [
      Thread.new { while (s = or_.readpartial(65_536)); out.bytesize < LIMIT ? out << s : (over = true); end rescue nil },
      Thread.new { while (s = er.readpartial(65_536)); err << s; err = err.byteslice(-8192, 8192) if err.bytesize > 65_536; end rescue nil }
    ]
    deadline = now + timeout
    st = nil
    sleep 0.003 until (st = Process.waitpid2(pid, Process::WNOHANG)) || over || now > deadline
    (Process.kill(:KILL, -pid) rescue nil)
    Process.waitpid(pid) unless st
    readers.each { it.join(2) || it.kill }
    [or_, er].each(&:close)
    status = if over then 'output-limit'
             elsif st.nil? then 'timeout'
             elsif st[1].signaled? then Signal.signame(st[1].termsig)
             else st[1].exitstatus end
    Ran.new(out, status, err)
  end

  def crash?(got, want) = (got.status == TRAP || CRASH.include?(got.status)) && got.status != want.status

  def parallel(items, jobs)
    q = Queue.new
    items.each_with_index { |x, i| q << [x, i] }
    q.close
    out = Array.new(items.size)
    Array.new(jobs) { Thread.new { while (x, i = q.pop); out[i] = yield(x); end } }.each(&:join)
    out
  end
end
