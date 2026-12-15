require 'minitest/autorun'
require 'ridl/runner'
require 'ridl/require'
require_relative '../ridlbe/test/config'

class ValuetypeSupportsOrderTest < Minitest::Test
  PREFIX = <<~IDL.freeze
    abstract interface A1 {};
    abstract interface A2 {};
    interface C1 {};
    interface C2 {};
  IDL

  def parse_idl(idl)
    parser = IDL::Parser.new(idlversion: 3, ignore_pidl: true)
    parser.parse(PREFIX + idl)
    parser.instance_variable_get(:@d).root
  end

  def test_concrete_interface_in_any_position
    root = parse_idl(<<~IDL)
      valuetype First supports C1, A1, A2 {};
      valuetype Middle supports A1, C1, A2 {};
      valuetype Last supports A1, A2, C1 {};
    IDL

    %w[First Middle Last].each do |name|
      vt = root.resolve(name)
      assert vt.supports_concrete_interface?, name
      assert vt.supports_abstract_interface?, name
      assert_equal 'C1', vt.interfaces.first.name.to_s, name
      assert_equal %w[A1 A2], vt.interfaces.drop(1).map { |i| i.name.to_s }, name
    end
  end

  def test_only_abstract_interfaces
    vt = parse_idl('valuetype V supports A2, A1 {};').resolve('V')
    refute vt.supports_concrete_interface?
    assert_equal %w[A2 A1], vt.interfaces.map { |i| i.name.to_s }
  end

  def test_rejects_two_concrete_interfaces_in_any_order
    ['valuetype V supports C1, C2 {};', 'valuetype V supports A1, C1, C2 {};', 'valuetype V supports C1, A1, C2 {};'].each do |idl|
      error = assert_raises(IDL::ParseError, idl) { parse_idl(idl) }
      assert_match(/Valuetypes can only inherit \(support\) a single concrete interface/, error.message, idl)
    end
  end

  def test_derived_valuetype_concrete_interface_compatibility
    root = parse_idl(<<~IDL)
      interface D1 : C1 {};
      valuetype B supports A1, C1 {};
      valuetype D : B supports A2, D1 {};
    IDL
    assert_equal 'D1', root.resolve('D').interfaces.first.name.to_s

    error = assert_raises(IDL::ParseError) do
      parse_idl('valuetype B supports A1, C1 {}; valuetype D : B supports A2, C2 {};')
    end
    assert_match(/cannot support concrete interface C2 because it does not derive from inherited concrete interfaces/, error.message)
  end
end
