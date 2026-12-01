require 'minitest/autorun'
require 'ridl/runner'
require 'ridl/require'
require_relative '../ridlbe/test/config'

class StructInheritanceTest < Minitest::Test
  def parse_idl(idl)
    parser = IDL::Parser.new(idlversion: 4, ignore_pidl: true)
    parser.parse(idl)
    parser.instance_variable_get(:@d).root
  end

  def test_accepts_new_members_in_derived_struct
    root = parse_idl(<<~IDL)
      struct Base { long id; };
      struct Middle : Base { string label; };
      typedef Middle MiddleAlias;
      struct Derived : MiddleAlias { double weight; };
    IDL

    assert_equal ['weight'], root.resolve('Derived').members.map { |m| m.name.to_s }
  end

  def test_rejects_member_redeclared_from_base
    error = assert_raises(IDL::ParseError) do
      parse_idl('struct Base { long id; }; struct Derived : Base { string id; };')
    end
    assert_match(/member id of IDL::AST::Struct Derived is already defined in base IDL::AST::Struct Base/, error.message)
  end

  def test_rejects_member_redeclared_from_indirect_base
    error = assert_raises(IDL::ParseError) do
      parse_idl(<<~IDL)
        struct Base { long id; };
        struct Middle : Base { string label; };
        typedef Middle MiddleAlias;
        struct Derived : MiddleAlias { long ID; };
      IDL
    end
    assert_match(/member ID of IDL::AST::Struct Derived is already defined in base IDL::AST::Struct Base/, error.message)
  end
end
