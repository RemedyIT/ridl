require 'minitest/autorun'
require 'ridl/runner'
require 'ridl/require'
require_relative '../ridlbe/test/config'

class StructBitsetBaseTest < Minitest::Test
  def parse(src)
    parser = IDL::Parser.new(idlversion: 4, ignore_pidl: true)
    parser.parse(src)
    parser.instance_variable_get(:@d).root
  end

  def assert_rejected(src, message)
    err = assert_raises(IDL::ParseError) { parse(src) }
    assert_includes err.message, message
  end

  def test_struct_rejects_non_struct_base
    assert_rejected('typedef long L; struct B : L {};',
                    'IDL::AST::Struct B cannot inherit from non structure IDL::Type::Long L')
    assert_rejected('typedef sequence<long> L; struct B : L {};',
                    'IDL::AST::Struct B cannot inherit from non structure sequence<IDL::Type::Long> L')
    assert_rejected('bitset A { bitfield<3> f; }; struct B : A { long g; };',
                    'IDL::AST::Struct B cannot inherit from non structure IDL::AST::BitSet A')
    assert_rejected('exception X {}; struct B : X {};',
                    'IDL::AST::Struct B cannot inherit from non structure IDL::AST::Exception X')
  end

  def test_bitset_rejects_non_bitset_base
    assert_rejected('typedef long L; bitset B : L { bitfield<3> f; };',
                    'IDL::AST::BitSet B cannot inherit from non bitset IDL::Type::Long L')
    assert_rejected('struct A { long f; }; bitset B : A { bitfield<3> g; };',
                    'IDL::AST::BitSet B cannot inherit from non bitset IDL::AST::Struct A')
  end

  def test_struct_rejects_forward_declared_base
    assert_rejected('struct A; struct B : A {};',
                    'cannot inherit from forward declared IDL::AST::Struct A')
  end

  def test_bases_through_typedef
    root = parse(<<~IDL)
      struct A { long f; };
      typedef A TA;
      struct B : TA { long g; };
      bitset BA { bitfield<3> f; };
      typedef BA TBA;
      bitset BB : TBA { bitfield<4> g; };
    IDL

    assert_equal 'TA', root.resolve('B').base.name
    bb = root.resolve('BB')
    assert_equal 'BA', bb.base.name
    assert_equal 7, bb.bitset_bits
  end
end
