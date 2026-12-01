require 'minitest/autorun'
require 'ridl/runner'
require 'ridl/require'
require_relative '../ridlbe/test/config'

class IntegerLiteralTest < Minitest::Test
  def parse_idl(idl)
    parser = IDL::Parser.new(idlversion: 3, ignore_pidl: true)
    parser.parse(idl)
    parser.instance_variable_get(:@d).root
  end

  def test_accepts_largest_integer_literals
    root = parse_idl(<<~IDL)
      const unsigned long long MAX = 18446744073709551615;
      const long long MIN = -9223372036854775808;
    IDL

    assert_equal 18_446_744_073_709_551_615, root.resolve('MAX').value
    assert_equal(-9_223_372_036_854_775_808, root.resolve('MIN').value)
  end

  def test_rejects_too_large_integer_literal
    error = assert_raises(IDL::ParseError) do
      parse_idl('const unsigned long long X = 18446744073709551616;')
    end
    assert_match(/not a valid integer: 18446744073709551616/, error.message)
  end

  def test_rejects_too_small_integer_literal
    error = assert_raises(IDL::ParseError) do
      parse_idl('const long long X = -9223372036854775809;')
    end
    assert_match(/not a valid integer: -9223372036854775809/, error.message)
  end
end
