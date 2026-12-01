require 'minitest/autorun'
require 'ridl/runner'
require 'ridl/require'
require_relative '../ridlbe/test/config'

class PragmaTest < Minitest::Test
  def parse_idl(idl)
    parser = IDL::Parser.new(idlversion: 3, ignore_pidl: true)
    parser.parse(idl)
    parser.instance_variable_get(:@d).root
  end

  def test_valid_pragmas
    root = parse_idl(<<~IDL)
      #pragma prefix "acme.com"
      interface A {};
      interface B {};
      interface C {};
      #pragma version B 2.3
      #pragma ID C "LOCAL:c"
      interface D {};
      typeid D "RMI:d:0123456789ABCDEF";
    IDL

    assert_equal 'IDL:acme.com/A:1.0', root.resolve('A').repository_id
    assert_equal 'IDL:acme.com/B:2.3', root.resolve('B').repository_id
    assert_equal 'LOCAL:c', root.resolve('C').repository_id
    assert_equal 'RMI:d:0123456789ABCDEF', root.resolve('D').repository_id
  end

  def test_rejects_malformed_prefix
    error = assert_raises(IDL::ParseError) { parse_idl("#pragma prefix noquotes\ninterface I {};") }
    assert_match(/invalid #pragma prefix noquotes; expected #pragma prefix "<prefix>"/, error.message)
  end

  def test_rejects_malformed_version
    error = assert_raises(IDL::ParseError) { parse_idl("interface I {};\n#pragma version I abc\n") }
    assert_match(/invalid #pragma version I abc; expected #pragma version <scoped name> <major>.<minor>/, error.message)
  end

  def test_rejects_malformed_id
    error = assert_raises(IDL::ParseError) { parse_idl("interface I {};\n#pragma ID I noquotes\n") }
    assert_match(/invalid #pragma ID I noquotes/, error.message)
  end

  def test_rejects_repository_id_without_format
    error = assert_raises(IDL::ParseError) { parse_idl("interface I {};\n#pragma ID I \"bogus\"\n") }
    assert_match(/invalid repository ID for I \(no format, e.g. 'IDL:'\): bogus/, error.message)

    assert_raises(IDL::ParseError) { parse_idl('interface I {}; typeid I "bogus";') }
  end

  def test_unknown_pragma_is_ignored
    root = parse_idl("#pragma something else\ninterface I {};")
    assert root.resolve('I')
  end
end
