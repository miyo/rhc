require 'test/unit'
require_relative 'async'

class CaptureFixture
  def evaluate(source)
    eval(source, binding)
  end
end

class TestCapture < Test::Unit::TestCase
  def evaluate(source)
    CaptureFixture.new.evaluate(source)
  end

  # Single variable
  def test_single
    assert_equal(100, evaluate(<<~CODE))
      x = 100
      a = async x
      await a
    CODE
  end

  # Multiple variables
  def test_multiple
    assert_equal(30, evaluate(<<~CODE))
      x = 10
      y = 20
      a = async (x + y)
      await a
    CODE
  end

  # Repeated reference
  def test_repeated
    assert_equal(100, evaluate(<<~CODE))
      x = 10
      a = async (x * x)
      await a
    CODE
  end

  # Method call with captured variable
  def test_method_call
    assert_equal(5050, evaluate(<<~CODE))
      n = 100
      a = async (1..n).sum
      await a
    CODE
  end

  # Capture at task creation
  def test_snapshot
    assert_equal(10, evaluate(<<~CODE))
      x = 10
      a = async x
      x = 20
      await a
    CODE
  end

  # Multiple tasks
  def test_multiple_tasks
    assert_equal(30, evaluate(<<~CODE))
      x = 10
      a = async x
      x = 20
      b = async x
      await a + await b
    CODE
  end

  # Mutable object isolation
  def test_object_copy
    assert_equal([[1, 2, 3], [1, 2]], evaluate(<<~CODE))
      x = [1, 2]
      a = async x.push(3)
      result = await a
      [result, x]
    CODE
  end

  # Nested block with snapshot capture
  def test_nested_snapshot
    assert_equal(5050, evaluate(<<~CODE))
      n = 100
      a = async (1..n).reduce(0) { |s, i| s + i }
      n = 200
      await a
    CODE
  end

  # Immutable integer capture without reassignment
  def test_immutable_integer
    assert_equal(5050, evaluate(<<~CODE))
      n = 100
      a = async (1..n).sum
      await a
    CODE
  end

  # Immutable integer capture in a nested block
  def test_nested_immutable_integer
    assert_equal(5050, evaluate(<<~CODE))
      n = 100
      a = async (1..n).reduce(0) { |s, i| s + i }
      await a
    CODE
  end

  # Nested block with multiple captured variables
  def test_nested_block
    assert_equal([10, 20, 30], evaluate(<<~CODE))
      x = 10
      array = [1, 2, 3]
      a = async array.map { |i| i * x }
      await a
    CODE
  end

  # Variable shadowing
  def test_shadowing
    assert_equal([2, 4, 6, 10], evaluate(<<~CODE))
      x = 10
      array = [1, 2, 3]
      a = async (array.map { |x| x * 2 } + [x])
      x = 100
      await a
    CODE
  end

  # Multiple nesting levels
  def test_deeply_nested
    assert_equal([[10, 20], [20, 40]], evaluate(<<~CODE))
      x = 10
      a = async [1, 2].map { |i| [1, 2].map { |j| i * j * x } }
      x = 100
      await a
    CODE
  end

  # Array literal
  def test_array_literal
    a = evaluate('async [1, 2, 3]')
    assert_equal([1, 2, 3], await(a))
  end

  # Method call on an array literal
  def test_array_method_call
    a = evaluate('async [1, 2, 3].sum')
    assert_equal(6, await(a))
  end

  # Simple assignment
  def test_write
    assert_equal([20, 10], evaluate(<<~CODE))
      x = 10
      a = async (x = 20)
      [await(a), x]
    CODE
  end

  # Read-modify-write
  def test_compound_write
    assert_equal([11, 10], evaluate(<<~CODE))
      x = 10
      a = async (x += 1)
      [await(a), x]
    CODE
  end

  # Multiple writes in an async expression
  def test_multiple_writes
    assert_equal([22, 10], evaluate(<<~CODE))
      x = 10
      a = async (x += 1; x *= 2; x)
      [await(a), x]
    CODE
  end

  # Independent writes in multiple tasks
  def test_independent_writes
    assert_equal([11, 12, 10], evaluate(<<~CODE))
      x = 10
      a = async (x += 1)
      b = async (x += 2)
      [await(a), await(b), x]
    CODE
  end

  # Snapshot capture with a write
  def test_write_snapshot
    assert_equal([11, 100], evaluate(<<~CODE))
      x = 10
      a = async (x += 1)
      x = 100
      [await(a), x]
    CODE
  end

  # Write from a nested block
  def test_nested_write
    assert_equal([[11, 13, 16], 10], evaluate(<<~CODE))
      x = 10
      a = async [1, 2, 3].map { |i| x += i }
      [await(a), x]
    CODE
  end

  # Write to a shadowed variable
  def test_shadowed_write
    assert_equal([[11, 12, 10], 100], evaluate(<<~CODE))
      x = 10
      a = async ([1, 2].map { |x| x += 10 } + [x])
      x = 100
      [await(a), x]
    CODE
  end

  # Local variable defined inside async
  def test_async_local_write
    assert_equal([20, nil], evaluate(<<~CODE))
      a = async (tmp = 10; tmp *= 2; tmp)
      [await(a), defined?(tmp)]
    CODE
  end

  # Conditional OR assignment
  def test_or_write
    assert_equal([20, nil], evaluate(<<~CODE))
      x = nil
      y = 20
      a = async (x ||= y)
      [await(a), x]
    CODE
  end

  # OR assignment with short-circuit evaluation
  def test_or_write_short_circuit
    assert_equal([10, 10], evaluate(<<~CODE))
      x = 10
      a = async (x ||= raise("unexpected evaluation"))
      [await(a), x]
    CODE
  end

  # Conditional AND assignment
  def test_and_write
    assert_equal([20, 10], evaluate(<<~CODE))
      x = 10
      y = 20
      a = async (x &&= y)
      [await(a), x]
    CODE
  end

  # AND assignment with short-circuit evaluation
  def test_and_write_short_circuit
    assert_equal([false, false], evaluate(<<~CODE))
      x = false
      a = async (x &&= raise("unexpected evaluation"))
      [await(a), x]
    CODE
  end

  # Multiple assignment
  def test_multi_write
    assert_equal([[30, 40], 10, 20], evaluate(<<~CODE))
      x = 10
      y = 20
      a = async (x, y = 30, 40; [x, y])
      [await(a), x, y]
    CODE
  end

  # Swap captured variables
  def test_swap
    assert_equal([[20, 10], 10, 20], evaluate(<<~CODE))
      x = 10
      y = 20
      a = async (x, y = y, x; [x, y])
      [await(a), x, y]
    CODE
  end

  # Multiple assignment inside a nested block
  def test_nested_multi_write
    assert_equal([[[20, 11], [11, 22]], 10, 20], evaluate(<<~CODE))
      x = 10
      y = 20
      a = async [1, 2].map { |i|
        x, y = y, x + i
        [x, y]
      }
      [await(a), x, y]
    CODE
  end

  # Multiple assignment with captured and local variables
  def test_mixed_multi_write
    assert_equal([[20, 30], 10, nil], evaluate(<<~CODE))
      x = 10
      a = async (x, tmp = 20, 30; [x, tmp])
      [await(a), x, defined?(tmp)]
    CODE
  end

end
