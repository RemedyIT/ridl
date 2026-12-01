require 'minitest/autorun'
require 'ridl/runner'
require 'ridl/require'
require_relative '../ridlbe/test/config'

class BitfieldSizeTest < Minitest::Test
  def parse_idl(idl)
    parser = IDL::Parser.new(idlversion: 4, ignore_pidl: true)
    parser.parse(idl)
    parser.instance_variable_get(:@d).root
  end

  def test_accepts_bits_within_destination_type
    root = parse_idl(<<~IDL)
      bitset B {
        bitfield<1, boolean> flag;
        bitfield<8, octet> byte;
        bitfield<16, short> half;
        bitfield<32, unsigned long> word;
        bitfield<3> small;
      };
    IDL

    assert_equal [1, 8, 16, 32, 3], root.resolve('B').select_members { true }.map(&:bits)
  end

  def test_rejects_bits_exceeding_destination_type
    {
      'bitfield<3, boolean> f;' => /\(3\) exceeds the size of its type IDL::Type::Boolean \(1\)/,
      'bitfield<10, octet> f;' => /\(10\) exceeds the size of its type IDL::Type::Octet \(8\)/,
      'bitfield<17, short> f;' => /\(17\) exceeds the size of its type IDL::Type::Short \(16\)/,
      'bitfield<33, unsigned long> f;' => /\(33\) exceeds the size of its type IDL::Type::ULong \(32\)/
    }.each do |field, message|
      error = assert_raises(IDL::ParseError, field) { parse_idl("bitset B { #{field} };") }
      assert_match message, error.message, field
    end
  end
end
