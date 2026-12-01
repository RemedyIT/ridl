require 'minitest/autorun'
require 'ridl/runner'
require 'ridl/require'
require_relative '../ridlbe/test/config'

class ExpressionOperationTest < Minitest::Test
  def parse_idl(idl)
    parser = IDL::Parser.new(idlversion: 3, ignore_pidl: true)
    parser.parse(idl)
    parser.instance_variable_get(:@d).root
  end

  def test_no_unused_checktype_methods
    # Boolean2.checktype and Float2.checktype were never called and referred
    # to an undefined variable; they must not come back as dead code.
    refute IDL::Expression::Operation::Boolean2.respond_to?(:checktype)
    refute IDL::Expression::Operation::Float2.respond_to?(:checktype)
  end

  def test_boolean_operations
    root = parse_idl(<<~IDL)
      const boolean T = TRUE | FALSE;
      const boolean F = TRUE & FALSE;
      const boolean X = TRUE ^ TRUE;
    IDL

    assert_equal true, root.resolve('T').value
    assert_equal false, root.resolve('F').value
    assert_equal false, root.resolve('X').value
  end

  def test_floating_point_operations
    root = parse_idl(<<~IDL)
      const double SUM = 1.5 + 2.5;
      const double PRODUCT = 1.5 * 2.0;
      const double QUOTIENT = 3.0 / 2.0;
    IDL

    assert_in_delta 4.0, root.resolve('SUM').value
    assert_in_delta 3.0, root.resolve('PRODUCT').value
    assert_in_delta 1.5, root.resolve('QUOTIENT').value
  end
end
