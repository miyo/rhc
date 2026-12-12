# 仕様を決めないといけない例

require_relative 'async'

class Counter
  def initialize
    @count = 0
  end

  async def increment
    @count += 1
  end

  def count
    @count
  end
end

c = Counter.new

a = c.increment
b = c.increment

p [await(a), await(b)]
p c.count
