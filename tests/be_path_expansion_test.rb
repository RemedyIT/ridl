require 'minitest/autorun'
require 'open3'
require 'rbconfig'
require 'ridl/runner'

class BePathExpansionTest < Minitest::Test
  def with_env(vars)
    saved = vars.keys.map { |k| [k, ENV[k]] }.to_h
    vars.each { |k, v| ENV[k] = v }
    yield
  ensure
    saved.each { |k, v| ENV[k] = v }
  end

  def test_expands_variables
    with_env('RIDL_TEST_ROOT' => '/opt/taox11') do
      assert_equal '/opt/taox11/ridlbe', IDL::Options.expand_env('$RIDL_TEST_ROOT/ridlbe')
      assert_equal '/opt/taox11\ridlbe', IDL::Options.expand_env('$RIDL_TEST_ROOT\ridlbe')
      assert_equal '/opt/taox11-x', IDL::Options.expand_env('${RIDL_TEST_ROOT}-x')
      assert_equal 'plain/path', IDL::Options.expand_env('plain/path')
    end
  end

  def test_unset_variable_is_an_error
    script = "require 'ridl/runner'; IDL::Options.expand_env('$RIDL_TEST_UNSET_VARIABLE/ridlbe', 'x.ridlrc')"
    _out, err, status = Open3.capture3({ 'RIDL_TEST_UNSET_VARIABLE' => nil }, RbConfig.ruby, '-I', File.expand_path('../lib', __dir__), '-e', script)
    refute status.success?
    assert_match(/Environment variable RIDL_TEST_UNSET_VARIABLE used in RIDL backend search path .* configured in x.ridlrc is not set/, err)
  end
end
