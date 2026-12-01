require 'minitest/autorun'
require 'open3'
require 'rbconfig'
require 'tmpdir'

class RidlcErrorsTest < Minitest::Test
  ROOT = File.expand_path('..', __dir__)

  def ridlc(*args)
    Open3.capture3(RbConfig.ruby, '-I', File.join(ROOT, 'lib'), '-I', ROOT,
                   '-e', "require 'ridl/ridl'; IDL.run", '--', ':test', *args)
  end

  def with_idl
    Dir.mktmpdir do |dir|
      file = File.join(dir, 'ok.idl')
      File.write(file, "const long C = 1;\n")
      yield file
    end
  end

  def test_valid_run
    with_idl do |file|
      out, err, status = ridlc(file)
      assert status.success?, err
      assert_match(/const C = 1/, out)
    end
  end

  def test_missing_input_file
    _out, err, status = ridlc('does_not_exist.idl')
    refute status.success?
    assert_match(/ridlc: cannot open input file does_not_exist.idl/, err)
    refute_match(/\.rb:\d+:in/, err)
  end

  def test_invalid_option
    with_idl do |file|
      _out, err, status = ridlc('--bogus', file)
      refute status.success?
      assert_match(/ridlc: invalid option: --bogus/, err)
      refute_match(/\.rb:\d+:in/, err)
    end
  end

  def test_idl_version
    with_idl do |file|
      %w[3 4].each do |version|
        _out, err, status = ridlc("--idl-version=#{version}", file)
        assert status.success?, err
      end

      _out, err, status = ridlc('--idl-version=5', file)
      refute status.success?
      assert_match(/ridlc: invalid argument: --idl-version=5/, err)
    end
  end
end
