require_relative 'async'

x = 10

a = async (x += 1)
b = async (x += 2)

p await a  # 11
p await b  # 12
p x        # 10
