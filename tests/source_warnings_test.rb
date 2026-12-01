require 'minitest/autorun'
require 'open3'
require 'rbconfig'

# The library sources must not contain expressions in void context: such a
# "possibly useless use of ..." warning points at a real mistake, for example
# a missing comma in a 'when' list. Only this warning is checked, as other
# warnings differ between Ruby versions.
class SourceWarningsTest < Minitest::Test
  Dir[File.expand_path('../lib/ridl/*.rb', __dir__)].sort.each do |source|
    define_method("test_#{File.basename(source, '.rb')}_compiles_without_warnings") do
      _out, err, status = Open3.capture3(RbConfig.ruby, '-wc', source)
      assert status.success?, err
      assert_empty err.lines.grep(/warning: possibly useless use/), err
    end
  end
end
