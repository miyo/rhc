require_relative 'async'

def calc(n)
  sum = 0
  n.times { |i| sum += i * i }
  sum
end

n = 100_000_000
a = b = nil

t = Process.clock_gettime(Process::CLOCK_MONOTONIC)

a = calc(n)
b = calc(n)

puts a + b
puts Process.clock_gettime(Process::CLOCK_MONOTONIC) - t
