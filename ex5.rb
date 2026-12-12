# 失敗する

require_relative 'async'

async def calc(n)
  n * 2
end

async def calc2(n)
  a = calc(n)
  b = calc(n)

  await(a) + await(b)
end

puts await(calc2(10))
