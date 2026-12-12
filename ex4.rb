# 失敗する

require_relative 'async'

@x = 10

async def calc(n)
  @x * n
end

puts await(calc(100))
