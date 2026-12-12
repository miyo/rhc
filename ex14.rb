require_relative 'async'

def calc(n)
  sum = 0
  n.times { |i| sum += i * i }
  sum
end

n = 100_000_000
a = b = nil

t = Process.clock_gettime(Process::CLOCK_MONOTONIC)

parallel do
  a = calc(n)
  b = calc(n)
end

puts a + b
puts Process.clock_gettime(Process::CLOCK_MONOTONIC) - t
