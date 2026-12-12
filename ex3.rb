# 失敗する

require_relative 'async'

class Calculator
  def initialize(x)
    @x = x
  end

  async def calc(n)
    @x * n
  end
end

c = Calculator.new(10)
a = c.calc(100)

puts await(a)
