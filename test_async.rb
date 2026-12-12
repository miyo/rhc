require 'test/unit'
require_relative 'async'

class AsyncFixture
  async def calc(n)
    n * 2
  end

  def evaluate(source)
    eval(source, binding)
  end
end

class TestAsync < Test::Unit::TestCase
  def setup
    @fixture = AsyncFixture.new
  end

  def evaluate(source)
    @fixture.evaluate(source)
  end

  # Existing async def syntax
  def test_async_def
    assert_equal(20, await(@fixture.calc(10)))
  end

  # Literal
  def test_literal
    a = evaluate('async 42')
    assert_kind_of(AsyncFuture, a)
    assert_equal(42, await(a))
  end

  # Arithmetic expression
  def test_expression
    a = evaluate('async (10 + 20)')
    assert_equal(30, await(a))
  end

  # Method call
  def test_method_call
    a = evaluate('async (1..100).sum')
    assert_equal(5050, await(a))
  end

  # Method chain
  def test_method_chain
    a = evaluate('async (1..10).to_a.reverse.first')
    assert_equal(10, await(a))
  end

  # Multiple asynchronous expressions
  def test_multiple
    a = evaluate('async (1..100).sum')
    b = evaluate('async (1..200).sum')
    assert_equal(25150, await(a) + await(b))
  end

  # Execution in a different Ractor
  def test_ractor
    a = evaluate('async Ractor.current.object_id')
    assert_not_equal(Ractor.current.object_id, await(a))
  end

  # Deferred exception
  def test_exception
    a = evaluate('async (raise "async error")')

    assert_raise(Ractor::RemoteError) do
      await(a)
    end
  end
end
