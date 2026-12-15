require 'minitest/autorun'
require 'ridl/runner'
require 'ridl/require'
require_relative '../ridlbe/test/config'

class TruncatableValuetypeTest < Minitest::Test
  def parse_idl(idl)
    parser = IDL::Parser.new(idlversion: 3, ignore_pidl: true)
    parser.parse(idl)
    parser.instance_variable_get(:@d).root
  end

  def test_accepts_truncatable_concrete_base
    root = parse_idl(<<~IDL)
      abstract valuetype Describable {};
      valuetype Base { public long id; };
      valuetype Derived : truncatable Base, Describable { public long extra; };
      eventtype BaseEvent { public long id; };
      eventtype DerivedEvent : truncatable BaseEvent {};
    IDL

    assert root.resolve('Derived').is_truncatable?
    assert root.resolve('DerivedEvent').is_truncatable?
  end

  def test_rejects_truncatable_abstract_base
    error = assert_raises(IDL::ParseError) do
      parse_idl(<<~IDL)
        abstract valuetype Describable {};
        valuetype V : truncatable Describable { public long id; };
      IDL
    end
    assert_match(/'truncatable' requires a concrete \(non-abstract\) first base value for IDL::AST::Valuetype V/, error.message)
  end

  def test_rejects_truncatable_in_abstract_valuetype
    assert_raises(IDL::ParseError) do
      parse_idl(<<~IDL)
        abstract valuetype A {};
        abstract valuetype B : truncatable A {};
      IDL
    end
  end

  def test_accepts_truncatable_template_parameter_base
    root = parse_idl(<<~IDL)
      module T<valuetype B> {
        valuetype V : truncatable B { public long extra; };
      };
      valuetype Base { public long id; };
      module T<Base> TB;
    IDL

    assert root.resolve('TB').resolve('V').is_truncatable?
  end
end
