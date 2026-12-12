require_relative 'async'

n = 100

a = async (1..n).reduce(0) { |s, i| s + i }

n = 200

p await a
