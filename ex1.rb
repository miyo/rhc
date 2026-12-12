require_relative 'async'

async def calc(n)
  (1..n).sum
end

a = calc(10_000_000)
b = calc(20_000_000)

puts await(a) + await(b)
