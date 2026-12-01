require 'minitest/autorun'
require 'open3'
require 'rbconfig'

class NullBackendOutputTest < Minitest::Test
  LIB = File.expand_path('../lib', __dir__)

  def ridlc(*args)
    Open3.capture3(RbConfig.ruby, '-I', LIB, '-e', "require 'ridl/ridl'; IDL.run", '--', *args)
  end

  def test_no_setup_message_by_default
    out, err, status = ridlc('-V')
    assert status.success?, err
    assert_match(/RIDL compiler/, out)
    refute_match(/Setup called/, out + err)
  end
end
