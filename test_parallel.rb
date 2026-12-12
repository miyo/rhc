require 'test/unit'
require_relative 'async'

class ParallelFixture
  def evaluate(source)
    eval(source, binding)
  end
end

class TestParallel < Test::Unit::TestCase
  def evaluate(source)
    ParallelFixture.new.evaluate(source)
  end

  # Single assignment
  def test_single
    assert_equal(30, evaluate(<<~CODE))
      a = nil

      parallel do
        a = 10 + 20
      end

      a
    CODE
  end

  # Independent assignments
  def test_independent
    assert_equal([5050, 20100], evaluate(<<~CODE))
      a = b = nil

      parallel do
        a = (1..100).sum
        b = (1..200).sum
      end

      [a, b]
    CODE
  end

  # Capture external variables
  def test_capture
    assert_equal([30, 200, 10, 20], evaluate(<<~CODE))
      x = 10
      y = 20
      a = b = nil

      parallel do
        a = x + y
        b = x * y
      end

      [a, b, x, y]
    CODE
  end

  # Implicit synchronization
  def test_barrier
    assert_equal(60, evaluate(<<~CODE))
      a = b = nil

      parallel do
        a = 20
        b = 40
      end

      a + b
    CODE
  end

  # Execution in separate Ractors
  def test_ractors
    main, a, b = evaluate(<<~CODE)
      main = Ractor.current.object_id
      a = b = nil

      parallel do
        a = Ractor.current.object_id
        b = Ractor.current.object_id
      end

      [main, a, b]
    CODE

    assert_not_equal(main, a)
    assert_not_equal(main, b)
    assert_not_equal(a, b)
  end

  # Object isolation
  def test_object_isolation
    assert_equal(
      [[1, 2, 3], [1, 2, 4], [1, 2]],
      evaluate(<<~CODE)
        x = [1, 2]
        a = b = nil

        parallel do
          a = x.push(3)
          b = x.push(4)
        end

        [a, b, x]
      CODE
    )
  end
end
