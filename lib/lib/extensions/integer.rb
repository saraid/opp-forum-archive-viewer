class Integer
  def grouped = to_s.gsub(/(\d)(?=(\d{3})+(?!\d))/, '\\1,')
end
