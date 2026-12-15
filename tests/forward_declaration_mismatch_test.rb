require 'minitest/autorun'
require 'ridl/runner'
require 'ridl/require'
require_relative '../ridlbe/test/config'

class ForwardDeclarationMismatchTest < Minitest::Test
  def parse(src)
    parser = IDL::Parser.new(idlversion: 3, ignore_pidl: true)
    parser.parse(src)
    parser.instance_variable_get(:@d).root
  end

  def assert_mismatch(src, message)
    err = assert_raises(IDL::ParseError) { parse(src) }
    assert_includes err.message, message
  end

  def test_interface_definition_mismatch
    assert_mismatch('abstract interface I; interface I {};',
                    'interface "I" does not match previous declaration as abstract interface.')
    assert_mismatch('interface I; local interface I {};',
                    'local interface "I" does not match previous declaration as interface.')
  end

  def test_interface_mismatch_in_reopened_module
    assert_mismatch('module M { abstract interface I; }; module M { interface I {}; };',
                    'interface "I" does not match previous declaration as abstract interface.')
  end

  def test_repeated_forward_declaration_mismatch
    assert_mismatch('abstract interface I; interface I;',
                    'interface "I" does not match previous declaration as abstract interface.')
    assert_mismatch('abstract valuetype V; valuetype V;',
                    'valuetype "V" does not match previous declaration as abstract valuetype.')
  end

  def test_valuetype_and_eventtype_definition_mismatch
    assert_mismatch('abstract valuetype V; valuetype V {};',
                    'valuetype "V" does not match previous declaration as abstract valuetype.')
    assert_mismatch('eventtype E; abstract eventtype E {};',
                    'abstract eventtype "E" does not match previous declaration as eventtype.')
  end

  def test_matching_forward_declarations
    root = parse(<<~IDL)
      abstract interface A; abstract interface A; abstract interface A {};
      local interface L; local interface L {};
      interface I; interface I; interface I {};
      abstract valuetype V; abstract valuetype V {};
    IDL
    assert root.resolve('A').is_abstract?
    assert root.resolve('L').is_local?
    assert root.resolve('V').is_abstract?
  end
end
