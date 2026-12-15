require 'minitest/autorun'
require 'ridl/runner'
require 'ridl/require'
require_relative '../ridlbe/test/config'

class BitfieldDefaultTypeTest < Minitest::Test
  def test_default_destination_types
    parser = IDL::Parser.new(idlversion: 4, ignore_pidl: true)
    parser.parse(<<~IDL)
      bitset B {
        bitfield<1> b1;
        bitfield<2> b2;
        bitfield<8> b8;
        bitfield<9> b9;
        bitfield<16> b16;
        bitfield<17> b17;
      };
      bitset C {
        bitfield<32> c32;
        bitfield<32> c64;
      };
      bitset D {
        bitfield<33> d33;
      };
    IDL
    root = parser.instance_variable_get(:@d).root
    types = %w[B C D].flat_map { |n| root.resolve(n).select_members { true } }.map { |f| [f.name.to_s, f.idltype.class] }.to_h

    assert_equal IDL::Type::Boolean, types['b1']
    assert_equal IDL::Type::Octet, types['b2']
    assert_equal IDL::Type::Octet, types['b8']
    assert_equal IDL::Type::UShort, types['b9']
    assert_equal IDL::Type::UShort, types['b16']
    assert_equal IDL::Type::ULong, types['b17']
    assert_equal IDL::Type::ULong, types['c32']
    assert_equal IDL::Type::ULongLong, types['d33']
  end

  def test_explicit_destination_type_is_kept
    parser = IDL::Parser.new(idlversion: 4, ignore_pidl: true)
    parser.parse('bitset B { bitfield<4, short> s; };')
    field = parser.instance_variable_get(:@d).root.resolve('B').select_members { true }.first
    assert_equal IDL::Type::Short, field.idltype.class
  end
end
