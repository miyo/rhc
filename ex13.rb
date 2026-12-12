a = b = c = d = e = nil
x = 10

parallel do
  a = x + 1
  b = x * 2
  c = a * 3
  d = b + 4
  e = c + d
end

puts e  # 57
