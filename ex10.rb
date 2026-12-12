require_relative 'async'

x = 10
array = [1, 2, 3]

a = async array.map { |i| i * x }

p await a
