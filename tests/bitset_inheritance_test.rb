require 'minitest/autorun'
require 'ridl/runner'
require 'ridl/require'
require_relative '../ridlbe/test/config'

class BitsetInheritanceTest < Minitest::Test
  def parse(src)
    parser = IDL::Parser.new(idlversion: 4, ignore_pidl: true)
    parser.parse(src)
    parser.instance_variable_get(:@d).root
  end

  def assert_rejected(src, message)
    err = assert_raises(IDL::ParseError) { parse(src) }
    assert_includes err.message, message
  end

  def test_rejects_redeclared_base_bitfield
    assert_rejected('bitset A { bitfield<3> f; }; bitset B : A { bitfield<3> f; };',
                    'bitfield f of IDL::AST::BitSet B is already defined in base IDL::AST::BitSet A')
  end

  def test_rejects_redeclared_base_bitfield_ignoring_case
    assert_rejected('bitset A { bitfield<3> f; }; bitset B : A { bitfield<3> F; };',
                    'bitfield F of IDL::AST::BitSet B is already defined in base IDL::AST::BitSet A')
  end

  def test_rejects_redeclared_indirect_base_bitfield
    assert_rejected('bitset A { bitfield<3> f; }; bitset B : A { bitfield<2> g; }; bitset C : B { bitfield<1> f; };',
                    'bitfield f of IDL::AST::BitSet C is already defined in base IDL::AST::BitSet A')
  end

  def test_accepts_distinct_and_anonymous_bitfields
    root = parse(<<~IDL)
      bitset A { bitfield<3> f; bitfield<2>; };
      bitset B : A { bitfield<2>; bitfield<3> g; };
    IDL

    assert_equal ['g'], root.resolve('B').bitfields.map(&:name).reject(&:empty?)
  end
end
