require 'test/unit'
require_relative 'async'

class AwaitFixture
  async def calc(n)
    n * 2
  end

  def identity(x)
    x
  end

  def evaluate(source)
    a = calc(10)
    b = calc(20)
    eval(source, binding)
  end
end

class TestAwait < Test::Unit::TestCase
  TEST_CASES = {
    simple:       ['identity await a',            20],
    addition:     ['identity await a + await b',  60],
    multiply:     ['identity await a * 2',        40],
    multiply_rhs: ['identity 2 * await a',        40],
    method_call:  ['identity await calc(10) + 1', 21],
    parentheses:  ['identity await(a) + await(b)', 60],
    power:        ['identity await a ** 2',      400],
  }

  TEST_CASES.each do |name, (source, expected)|
    define_method("test_#{name}") do
      assert_equal(expected, AwaitFixture.new.evaluate(source))
    end
  end
end
