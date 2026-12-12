require_relative 'async'

a = b = nil

parallel do
  a = (1..100).sum
  b = (1..200).sum
end

puts a + b  # 25150

# a = b = nil
# 
# __future_a = async (1..100).sum
# __future_b = async (1..200).sum
# 
# a = await __future_a
# b = await __future_b
# 
# puts a + b
