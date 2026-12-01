require 'minitest/autorun'
require 'ridl/runner'
require 'ridl/require'
require_relative '../ridlbe/test/config'

class DerivedHomeTest < Minitest::Test
  COMPONENTS = <<~IDL.freeze
    component Base {};
    component Derived : Base {};
    component MoreDerived : Derived {};
    component Other {};
    home BaseHome manages Base {};
  IDL

  def parse_idl(idl)
    parser = IDL::Parser.new(idlversion: 3, ignore_pidl: true)
    parser.parse(COMPONENTS + idl)
    parser.instance_variable_get(:@d).root
  end

  def test_accepts_same_or_derived_component
    root = parse_idl(<<~IDL)
      home SameHome : BaseHome manages Base {};
      home DerivedHome : BaseHome manages Derived {};
      home IndirectHome : DerivedHome manages MoreDerived {};
      home GrandHome : BaseHome manages MoreDerived {};
    IDL

    assert_equal 'MoreDerived', root.resolve('IndirectHome').managed_component.name
  end

  def test_rejects_unrelated_component
    error = assert_raises(IDL::ParseError) { parse_idl('home OtherHome : BaseHome manages Other {};') }
    assert_match(/IDL::AST::Home OtherHome derived from BaseHome must manage Base or a component derived from it, not Other/, error.message)
  end

  def test_rejects_base_component_of_base_home_component
    error = assert_raises(IDL::ParseError) do
      parse_idl('home DerivedHome : BaseHome manages Derived {}; home Wrong : DerivedHome manages Base {};')
    end
    assert_match(/must manage Derived or a component derived from it, not Base/, error.message)
  end
end
