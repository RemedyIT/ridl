require 'minitest/autorun'
require 'ridl/runner'
require 'ridl/require'
require_relative '../ridlbe/test/config'

class AbstractValuetypeTest < Minitest::Test
  def parse_idl(idl)
    parser = IDL::Parser.new(idlversion: 3, ignore_pidl: true)
    parser.parse(idl)
    parser.instance_variable_get(:@d).root
  end

  def test_rejects_state_member_with_statemember_message
    error = assert_raises(IDL::ParseError) do
      parse_idl('abstract valuetype A { public long x; };')
    end
    assert_match(/cannot define statemember x on abstract IDL::AST::Valuetype A/, error.message)
  end

  def test_rejects_factory_with_factory_message
    error = assert_raises(IDL::ParseError) do
      parse_idl('abstract valuetype A { factory make(); };')
    end
    assert_match(/cannot define factory make on abstract IDL::AST::Valuetype A/, error.message)
  end

  def test_accepts_operations_and_attributes
    root = parse_idl('abstract valuetype A { long op(); attribute long size; };')
    assert root.resolve('A').is_abstract?
  end
end
