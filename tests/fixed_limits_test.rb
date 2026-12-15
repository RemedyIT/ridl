require 'minitest/autorun'
require 'ridl/runner'
require 'ridl/require'
require_relative '../ridlbe/test/config'

class FixedLimitsTest < Minitest::Test
  def parse_idl(idl)
    parser = IDL::Parser.new(idlversion: 3, ignore_pidl: true)
    parser.parse(idl)
    parser.instance_variable_get(:@d).root
  end

  def test_accepts_valid_fixed_types_and_literals
    root = parse_idl(<<~IDL)
      typedef fixed<31,2> Max;
      typedef fixed<5,5> Fraction;
      const fixed DIGITS31 = 1234567890123456789012345678901d;
      const fixed LEADING_ZEROS = 000000000000000000000000000000001.5d;
      const fixed TRAILING_ZEROS = 1.50000000000000000000000000000000d;
    IDL

    assert_equal 31, root.resolve('Max').idltype.digits
    assert_equal 5, root.resolve('Fraction').idltype.scale
    assert_equal '1234567890123456789012345678901d', root.resolve('DIGITS31').value
  end

  def test_rejects_scale_larger_than_digits
    error = assert_raises(IDL::ParseError) { parse_idl('typedef fixed<3,5> F;') }
    assert_match(/scale 5 of fixed<3,5> cannot be larger than its digits/, error.message)
  end

  def test_rejects_more_than_31_digits
    error = assert_raises(IDL::ParseError) { parse_idl('typedef fixed<32,2> F;') }
    assert_match(/significant digits for Fixed should be in the range/, error.message)
  end

  def test_rejects_literal_with_more_than_31_significant_digits
    error = assert_raises(IDL::ParseError) do
      parse_idl('const fixed F = 12345678901234567890123456789012d;')
    end
    assert_match(/fixed point literal 12345678901234567890123456789012d has more than 31 significant digits/, error.message)

    assert_raises(IDL::ParseError) { parse_idl('const fixed F = 1234567890123456.7890123456789012d;') }
  end
end
