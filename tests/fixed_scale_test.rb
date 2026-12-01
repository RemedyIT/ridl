require 'minitest/autorun'
require 'ridl/runner'
require 'ridl/require'
require_relative '../ridlbe/test/config'

class FixedScaleTest < Minitest::Test
  def parse_idl(idl)
    parser = IDL::Parser.new(idlversion: 3, ignore_pidl: true)
    parser.parse(idl)
    parser.instance_variable_get(:@d).root
  end

  def test_accepts_scale_zero
    root = parse_idl(<<~IDL)
      typedef fixed<5,0> Whole;
      const Whole AMOUNT = 123d;
      struct S { Whole w; };
      const short NO_SCALE = 0;
      typedef fixed<9,NO_SCALE> FromConst;
    IDL

    whole = root.resolve('Whole').idltype
    assert_equal 5, whole.digits
    assert_equal 0, whole.scale
    assert_equal '123d', root.resolve('AMOUNT').value
    assert_equal 0, root.resolve('FromConst').idltype.scale
  end

  def test_rejects_negative_scale
    error = assert_raises(IDL::ParseError) { parse_idl('typedef fixed<5,-1> F;') }
    assert_match(/must be non-negative integer: -1/, error.message)
  end

  def test_digits_must_be_positive
    error = assert_raises(IDL::ParseError) { parse_idl('typedef fixed<0,0> F;') }
    assert_match(/must be positive integer/, error.message)
  end
end
