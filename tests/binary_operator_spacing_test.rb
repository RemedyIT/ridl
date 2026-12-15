require 'minitest/autorun'
require 'ridl/runner'
require 'ridl/require'
require_relative '../ridlbe/test/config'

class BinaryOperatorSpacingTest < Minitest::Test
  def parse_idl(idl, idlversion = 3)
    parser = IDL::Parser.new(idlversion: idlversion, ignore_pidl: true)
    parser.parse(idl)
    parser.instance_variable_get(:@d).root
  end

  def test_plus_and_minus_without_spaces
    root = parse_idl(<<~IDL)
      const long N = 5;
      const long ADD = 2+3;
      const long SUB = 5-3;
      const long FROM_CONST = N-1;
      const long PAREN = (2)+3;
      const long SPACE_BEFORE = 7 -1;
      const double SUM = 1.5+2.5;
      typedef long Array[N-1];
    IDL

    assert_equal 5, root.resolve('ADD').value
    assert_equal 2, root.resolve('SUB').value
    assert_equal 4, root.resolve('FROM_CONST').value
    assert_equal 5, root.resolve('PAREN').value
    assert_equal 6, root.resolve('SPACE_BEFORE').value
    assert_in_delta 4.0, root.resolve('SUM').value
    assert_equal [4], root.resolve('Array').idltype.sizes
  end

  def test_macro_with_expression
    root = parse_idl(<<~IDL)
      #define SIZE (2+3)
      const long X = SIZE;
    IDL

    assert_equal 5, root.resolve('X').value
  end

  def test_signed_literals_are_unchanged
    root = parse_idl(<<~IDL, 4)
      const long NEG = -5;
      const long MIN = -2147483648;
      const long DOUBLE_NEG = 2 - -3;
      const double NEG_FLOAT = -1.5;
      union U switch (long) { case -1: long a; case 1-3: long b; };
      @range(min=-5, max=5) struct S { long m; };
    IDL

    assert_equal(-5, root.resolve('NEG').value)
    assert_equal(-2_147_483_648, root.resolve('MIN').value)
    assert_equal 5, root.resolve('DOUBLE_NEG').value
    assert_in_delta(-1.5, root.resolve('NEG_FLOAT').value)
    assert_equal [-1, -2], root.resolve('U').members.map { |m| m.labels.first.value }
    assert_equal(-5, root.resolve('S').annotations[:range].first.fields[:min])
  end

  def test_preprocessor_condition_with_minus
    root = parse_idl(<<~IDL)
      #define V 3
      #if V-1 > 1
      const long P = 1;
      #else
      const long P = 2;
      #endif
    IDL

    assert_equal 1, root.resolve('P').value
  end
end
