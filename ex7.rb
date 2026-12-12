require_relative 'async'

a = async { (1..100).sum }
b = async { (1..200).sum }

puts await a + await b
