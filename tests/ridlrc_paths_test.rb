require 'minitest/autorun'
require 'ridl/runner'
require 'tmpdir'

class RidlrcPathsTest < Minitest::Test
  def test_windows_paths_keep_drive_letters
    assert_equal ['C:\work\.ridlrc', 'D:\other\.ridlrc'],
                 IDL::Options.split_rc_paths('C:\work\.ridlrc;D:\other\.ridlrc', ';')
  end

  def test_unix_paths_split_on_colon_and_semicolon
    assert_equal ['/a/.ridlrc', '/b/.ridlrc', '/c/.ridlrc'],
                 IDL::Options.split_rc_paths('/a/.ridlrc:/b/.ridlrc;/c/.ridlrc', ':')
  end

  def test_empty_and_unset
    assert_equal [], IDL::Options.split_rc_paths(nil)
    assert_equal [], IDL::Options.split_rc_paths('')
    assert_equal ['/a/.ridlrc'], IDL::Options.split_rc_paths('/a/.ridlrc::', ':')
  end

  def test_load_config_from_ridlrc
    Dir.mktmpdir do |dir|
      rc = File.join(dir, 'my.ridlrc')
      File.write(rc, '{ "backend": "test" }')
      saved = ENV['RIDLRC']
      begin
        ENV['RIDLRC'] = rc
        options = IDL::Options.new
        Dir.chdir(dir) { IDL::Options.load_config(options) }
        assert_equal 'test', options[:backend]
      ensure
        ENV['RIDLRC'] = saved
      end
    end
  end
end
