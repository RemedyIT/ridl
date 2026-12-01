require 'minitest/autorun'
require 'ridl/runner'
require 'ridl/require'
require_relative '../ridlbe/test/config'

class BitComplementTest < Minitest::Test
  def parse_idl(idl)
    parser = IDL::Parser.new(idlversion: 3, ignore_pidl: true)
    parser.parse(idl)
    parser.instance_variable_get(:@d).root
  end

  def test_complement_uses_type_of_unsigned_constant
    root = parse_idl(<<~IDL)
      const octet O = ~0;
      const unsigned short US = ~1;
      const unsigned long UL = ~0;
      const unsigned long UL256 = ~256;
      const unsigned long long ULL = ~0;
    IDL

    assert_equal 0xff, root.resolve('O').value
    assert_equal 0xfffe, root.resolve('US').value
    assert_equal 0xffffffff, root.resolve('UL').value
    assert_equal 0xfffffeff, root.resolve('UL256').value
    assert_equal 0xffffffffffffffff, root.resolve('ULL').value
  end

  def test_complement_uses_type_of_signed_constant
    root = parse_idl(<<~IDL)
      const short S = ~0;
      const long L = ~0;
      const long L300 = ~300;
      const long long LL = ~-1;
    IDL

    assert_equal(-1, root.resolve('S').value)
    assert_equal(-1, root.resolve('L').value)
    assert_equal(-301, root.resolve('L300').value)
    assert_equal 0, root.resolve('LL').value
  end

  def test_complement_through_typedef_and_constant_reference
    root = parse_idl(<<~IDL)
      typedef unsigned long Mask;
      const Mask ALL = ~0;
      const unsigned long ZERO = 0;
      const unsigned long FROM_CONST = ~ZERO;
    IDL

    assert_equal 0xffffffff, root.resolve('ALL').value
    assert_equal 0xffffffff, root.resolve('FROM_CONST').value
  end
end
