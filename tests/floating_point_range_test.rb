require 'minitest/autorun'
require 'ridl/runner'
require 'ridl/require'
require_relative '../ridlbe/test/config'

class FloatingPointRangeTest < Minitest::Test
  def parse_idl(idl)
    parser = IDL::Parser.new(idlversion: 3, ignore_pidl: true)
    parser.parse(idl)
    parser.instance_variable_get(:@d).root
  end

  def test_accepts_values_in_range
    root = parse_idl(<<~IDL)
      const float F_MAX = 3.4e38;
      const float F_NEG = -3.4e38;
      const float F_SMALL = 1.5;
      const double D_BIG = 1e300;
      const double D_NEG = -1.7e308;
      const long double LD = 1e300;
    IDL

    assert_in_delta 3.4e38, root.resolve('F_MAX').value, 1e30
    assert_in_delta 1.5, root.resolve('F_SMALL').value
    assert_in_delta 1e300, root.resolve('D_BIG').value, 1e290
    assert_in_delta 1e300, root.resolve('LD').value, 1e290
  end

  def test_rejects_float_out_of_range
    error = assert_raises(IDL::ParseError) { parse_idl('const float F = 1e39;') }
    assert_match(/1.0e\+39 is out of range for IDL::Type::Float/, error.message)

    assert_raises(IDL::ParseError) { parse_idl('const float F = -1e39;') }
  end

  def test_rejects_double_out_of_range
    error = assert_raises(IDL::ParseError) { parse_idl('const double D = 1e400;') }
    assert_match(/Infinity is out of range/, error.message)
  end

  def test_rejects_float_result_out_of_range
    assert_raises(IDL::ParseError) { parse_idl('const float F = 1e38 * 10.0;') }
  end
end
