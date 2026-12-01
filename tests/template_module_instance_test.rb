require 'minitest/autorun'
require 'ridl/runner'
require 'ridl/require'
require_relative '../ridlbe/test/config'

class TemplateModuleInstanceTest < Minitest::Test
  TEMPLATE = "module T<typename X> { typedef X A; };\n".freeze

  def parse_idl(idl)
    parser = IDL::Parser.new(idlversion: 3, ignore_pidl: true)
    parser.parse(TEMPLATE + idl)
    parser.instance_variable_get(:@d).root
  end

  def test_instances_with_different_names
    root = parse_idl('module T<long> TL; module T<short> TS;')
    assert_kind_of IDL::Type::Long, root.resolve('TL').resolve('A').idltype.resolved_type
    assert_kind_of IDL::Type::Short, root.resolve('TS').resolve('A').idltype.resolved_type
  end

  def test_rejects_second_instance_with_the_same_name
    error = assert_raises(IDL::ParseError) { parse_idl('module T<long> TL; module T<short> TL;') }
    assert_match(/IDL::AST::Module TL is already defined; cannot define it as instance of template module T/, error.message)
  end

  def test_rejects_instance_with_the_name_of_an_existing_module
    error = assert_raises(IDL::ParseError) { parse_idl('module TL { typedef long B; }; module T<short> TL;') }
    assert_match(/IDL::AST::Module TL is already defined/, error.message)
  end

  def test_module_reopening_is_unchanged
    root = parse_idl('module M { typedef long A; }; module M { typedef short B; };')
    assert root.resolve('M').resolve('B')
  end
end
