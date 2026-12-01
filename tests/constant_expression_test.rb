require 'minitest/autorun'
require 'ridl/runner'
require 'ridl/require'
require_relative '../ridlbe/test/config'

class ConstantExpressionTest < Minitest::Test
  def parse_idl(idl)
    parser = IDL::Parser.new(idlversion: 3, ignore_pidl: true)
    parser.parse(idl)
    parser.instance_variable_get(:@d).root
  end

  def const(root, name)
    root.resolve(name)
  end

  def test_chained_integer_operations
    root = parse_idl(<<~IDL)
      const long SMALL = 3 + 4 + 5;
      const long LARGE = 300 + 400 + 5;
      const long MIXED = (1 + 2) * 3 - 4 / 2;
      const long SHIFTED = 1 << 2 | 1;
      const long NEGATED = -(3 + 4);
      const unsigned long long BIG = 1000000000 * 1000000000 + 1;
    IDL

    assert_equal 12, const(root, 'SMALL').value
    assert_equal 705, const(root, 'LARGE').value
    assert_equal 7, const(root, 'MIXED').value
    assert_equal 5, const(root, 'SHIFTED').value
    assert_equal(-7, const(root, 'NEGATED').value)
    assert_equal 1_000_000_000_000_000_001, const(root, 'BIG').value
  end

  def test_chained_operations_with_constant_references
    root = parse_idl(<<~IDL)
      const long BASE = 1 + 2;
      const long DERIVED = BASE * 2 + 1;
      typedef long Matrix[BASE + 1][DERIVED - 1];
    IDL

    assert_equal 7, const(root, 'DERIVED').value
    assert_equal [4, 6], root.resolve('Matrix').idltype.sizes
  end

  def test_chained_floating_point_operations
    root = parse_idl(<<~IDL)
      const double SUM = 1.5 + 2.5 + 1.0;
      const double NEGATED = -(1.5 + 2.5);
    IDL

    assert_in_delta 5.0, const(root, 'SUM').value
    assert_in_delta(-4.0, const(root, 'NEGATED').value)
  end

  def test_operation_types_are_type_instances
    root = parse_idl(<<~IDL)
      const long OCTETS = 3 + 4;
      const long SHORTS = 1000 + 2000;
      const long NEGATIVE = 1 - 3000;
      const double FLOATS = -1.5;
    IDL

    %w[OCTETS SHORTS NEGATIVE FLOATS].each do |name|
      idltype = const(root, name).expression.idltype
      assert_kind_of IDL::Type, idltype, name
      assert_respond_to idltype, :resolved_type, name
    end
    assert_kind_of IDL::Type::Octet, const(root, 'OCTETS').expression.idltype
    assert_kind_of IDL::Type::UShort, const(root, 'SHORTS').expression.idltype
    assert_kind_of IDL::Type::Short, const(root, 'NEGATIVE').expression.idltype
    assert_kind_of IDL::Type::Float, const(root, 'FLOATS').expression.idltype
  end

  def test_tiny_short_range
    assert_includes IDL::Type::TinyShort::Range, -0x80
    assert_includes IDL::Type::TinyShort::Range, 0x7f
    refute_includes IDL::Type::TinyShort::Range, 0x80
    assert_raises(RuntimeError) { IDL::Type::TinyShort.new.narrow(128) }

    root = parse_idl('const short S = 300;')
    assert_kind_of IDL::Type::Short, const(root, 'S').expression.idltype
  end
end
