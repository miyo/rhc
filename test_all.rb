Dir.glob(File.join(__dir__, 'test_*.rb')).sort.each do |file|
  require file unless file == __FILE__
end
