require_relative 'async'

x = [1, 2]
a = async(x) { |x| x.push(3) }

p await(a)  # [1, 2, 3]
p x         # [1, 2]
