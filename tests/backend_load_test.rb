require 'minitest/autorun'
require 'open3'
require 'rbconfig'
require 'tmpdir'
require 'fileutils'

class BackendLoadTest < Minitest::Test
  LIB = File.expand_path('../lib', __dir__)

  def ridlc(be_path, *args)
    Open3.capture3(RbConfig.ruby, '-I', LIB, '-I', be_path, '-e', "require 'ridl/ridl'; IDL.run", '--', *args)
  end

  def write_backend(dir, dir_name, registered_name)
    FileUtils.mkdir_p(File.join(dir, 'ridlbe', dir_name))
    File.write(File.join(dir, 'ridlbe', dir_name, 'require.rb'), <<~RUBY)
      IDL::Backend.configure('#{registered_name}', __dir__, 'Probe backend', 'none', { major: 0, minor: 1, release: 0 }) do |becfg|
        becfg.on_process_input { |_parser, _options| }
      end
    RUBY
  end

  def test_backend_registering_another_name
    Dir.mktmpdir do |dir|
      write_backend(dir, 'probe', 'other_name')
      _out, err, status = ridlc(dir, ':probe', '-V')
      refute status.success?
      assert_match(/RIDL backend \[:probe\] was loaded from ridlbe\/probe\/require but does not register a backend named 'probe'/, err)
      refute_match(/NoMethodError/, err)
    end
  end

  def test_backend_registering_its_name
    Dir.mktmpdir do |dir|
      write_backend(dir, 'probe', 'probe')
      out, err, status = ridlc(dir, ':probe', '-V')
      assert status.success?, err
      assert_match(/Probe backend/, out)
    end
  end

  def test_missing_backend
    Dir.mktmpdir do |dir|
      _out, err, status = ridlc(dir, ':does_not_exist', '-V')
      refute status.success?
      assert_match(/Cannot load RIDL backend \[:does_not_exist\]/, err)
    end
  end
end
