class Pathname
  def recurse_files(&)
    Enumerator.new do |yielder|
      recursor = lambda do
        case
        when _1.directory?
          _1.children.each(&recursor)
        when _1.file?
          yielder << _1
        end
      end
      children.each(&recursor)
    end
  end

  def html? = extname == '.html'
end
