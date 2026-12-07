require "zlib"

package, source = ARGV
manual_root = File.join(package, "share", "man")
# Older gems use man/; 2.5.x installs its originals under lib/bundler/man/.
pages = Dir.glob(File.join(source, "**", "man", "*.[1-9]")).sort
abort "missing upstream manuals" if pages.empty?

expected = pages.map do |page|
  abort "invalid upstream manual: #{page}" unless File.file?(page) && !File.symlink?(page)
  section = File.extname(page).delete_prefix(".")
  relative = File.join("man#{section}", "#{File.basename(page)}.gz")
  installed = File.join(manual_root, relative)
  abort "missing compressed manual: #{relative}" unless File.file?(installed) && !File.symlink?(installed)
  contents = Zlib::GzipReader.open(installed) { |reader| reader.read }
  abort "changed manual contents: #{relative}" unless contents.b == File.binread(page)
  relative
end

actual = Dir.glob(File.join(manual_root, "**", "*")).reject { |path| File.directory?(path) }
actual = actual.map { |path| path.delete_prefix("#{manual_root}/") }.sort
abort "unexpected installed manual inventory" unless actual == expected.sort
abort "missing bundle manual" unless expected.include?("man1/bundle.1.gz")
abort "missing Gemfile manual" unless expected.include?("man5/gemfile.5.gz")
puts "manuals-ok"
