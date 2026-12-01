require 'minitest/autorun'
require 'ridl/runner'
require 'ridl/require'
require_relative '../ridlbe/test/config'

class ExceptionTypeTest < Minitest::Test
  X = "exception X { long a; };\n".freeze

  def parse_idl(idl, idlversion = 4)
    parser = IDL::Parser.new(idlversion: idlversion, ignore_pidl: true)
    parser.parse(X + idl)
    parser.instance_variable_get(:@d).root
  end

  def test_exception_is_defined
    root = parse_idl('interface I { void f() raises (X); };')
    assert root.resolve('X').is_defined?
    assert_equal 'X', root.resolve('I').resolve('f').raises.first.node.name
  end

  def test_rejects_duplicate_exception_definition
    error = assert_raises(IDL::ParseError) { parse_idl('exception X { string b; };') }
    assert_match(/IDL::AST::Exception "X" is already defined/, error.message)
  end

  def test_rejects_exception_as_data_type
    {
      'interface I { X f(); };' => /Exception X is not allowed as return type of an operation/,
      'valuetype V { X f(); };' => /Exception X is not allowed as return type of an operation/,
      'valuetype V { public X x1; };' => /Exception X is not allowed as state member/,
      'typedef X XT;' => /Exception X is not allowed in typedef XT/,
      'typedef sequence<X> XS;' => /Exception X is not allowed in typedef XS/,
      'typedef X XA[2];' => /Exception X is not allowed in typedef XA/,
      'typedef map<long, X> XM;' => /Exception X is not allowed in typedef XM/,
      'valuetype B X;' => /Exception X is not allowed in Valuebox B/,
      'struct D : X { long b; };' => /cannot inherit from non structure IDL::AST::Exception X/
    }.each do |idl, message|
      error = assert_raises(IDL::ParseError, idl) { parse_idl(idl) }
      assert_match message, error.message, idl
    end
  end
end
