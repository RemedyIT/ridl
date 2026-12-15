require 'minitest/autorun'
require 'ridl/runner'
require 'ridl/require'
require_relative '../ridlbe/test/config'

class ValuetypeSupportedMemberTest < Minitest::Test
  def parse_idl(idl)
    parser = IDL::Parser.new(idlversion: 3, ignore_pidl: true)
    parser.parse(idl)
    parser.instance_variable_get(:@d).root
  end

  def test_accepts_new_members
    root = parse_idl(<<~IDL)
      interface Base { void ping(); };
      interface Iface : Base { attribute long count; };
      valuetype V supports Iface { void other(); attribute string label; };
    IDL

    assert_equal ['other'], root.resolve('V').interface_members.select { |m| m.is_a?(IDL::AST::Operation) }.map { |m| m.name.to_s }
  end

  def test_rejects_redefined_members_of_supported_interfaces
    {
      'interface I { void f(); }; valuetype V supports I { void f(); };' => "Operation 'I::f'",
      'interface I { attribute long attr1; }; valuetype V supports I { attribute short attr1; };' => "Attribute 'I::attr1'",
      'abstract interface I { void f(); }; valuetype V supports I { void f(); };' => "Operation 'I::f'",
      'interface B { void f(); }; interface I : B {}; valuetype V supports I { void F(); };' => "Operation 'B::f'",
      'interface I { void f(); }; valuetype B supports I {}; valuetype V : B { void f(); };' => "Operation 'I::f'"
    }.each do |idl, member|
      error = assert_raises(IDL::ParseError, idl) { parse_idl(idl) }
      assert_match(/IDL::AST::#{Regexp.escape(member)} cannot be overridden/, error.message, idl)
    end
  end
end
