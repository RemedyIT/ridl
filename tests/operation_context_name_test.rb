require 'minitest/autorun'
require 'ridl/runner'
require 'ridl/require'
require_relative '../ridlbe/test/config'

class OperationContextNameTest < Minitest::Test
  def parse_idl(idl)
    parser = IDL::Parser.new(idlversion: 3, ignore_pidl: true)
    parser.parse(idl)
    parser.instance_variable_get(:@d).root
  end

  def test_accepts_valid_context_names
    root = parse_idl('interface I { void f() context ("user", "app.name", "my_ctx", "trace-id", "sys*"); };')
    assert_equal ['user', 'app.name', 'my_ctx', 'trace-id', 'sys*'], root.resolve('I').resolve('f').context
  end

  def test_rejects_invalid_context_names
    ['', '*', '1abc', 'a b', 'a*b', 'a**', ' a'].each do |name|
      error = assert_raises(IDL::ParseError, name.inspect) do
        parse_idl("interface I { void f() context (\"#{name}\"); };")
      end
      assert_match(/invalid context name #{Regexp.escape(name.inspect)} for IDL::AST::Operation I::f/, error.message, name.inspect)
    end
  end

  def test_operation_without_context
    root = parse_idl('interface I { void f(); };')
    assert_nil root.resolve('I').resolve('f').context
  end
end
