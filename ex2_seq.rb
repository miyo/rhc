def calc(n)
  sum = 0
  n.times do |i|
    sum += i * i
  end
  sum
end

t = Process.clock_gettime(Process::CLOCK_MONOTONIC)

a = calc(100_000_000)
b = calc(100_000_000)

puts a + b

puts Process.clock_gettime(Process::CLOCK_MONOTONIC) - t
