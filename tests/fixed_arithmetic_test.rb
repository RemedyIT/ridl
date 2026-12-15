require 'minitest/autorun'
require 'ridl/runner'
require 'ridl/require'
require_relative '../ridlbe/test/config'

class FixedArithmeticTest < Minitest::Test
  def parse_idl(idl)
    parser = IDL::Parser.new(idlversion: 3, ignore_pidl: true)
    parser.parse(idl)
    parser.instance_variable_get(:@d).root
  end

  def test_fixed_point_operations
    root = parse_idl(<<~IDL)
      const fixed ADD = 1.5d + 2.25d;
      const fixed SUB = 3.5d - 1.25d;
      const fixed MUL = 1.5d * 2d;
      const fixed DIV = 2d / 8d;
      const fixed NEG = -(1.5d);
      const fixed SHORT_FORMS = .5d * 3.d;
    IDL

    assert_equal '3.75d', root.resolve('ADD').value
    assert_equal '2.25d', root.resolve('SUB').value
    assert_equal '3d', root.resolve('MUL').value
    assert_equal '0.25d', root.resolve('DIV').value
    assert_equal '-1.5d', root.resolve('NEG').value
    assert_equal '1.5d', root.resolve('SHORT_FORMS').value
  end

  def test_division_is_truncated_to_31_digits
    root = parse_idl('const fixed THIRD = 1d / 3d;')
    assert_equal "0.#{'3' * 31}d", root.resolve('THIRD').value
  end

  def test_fixed_with_integer_operand_and_constant_reference
    root = parse_idl(<<~IDL)
      const fixed BASE = 1.5d + 2;
      const fixed DOUBLED = BASE * 2d;
    IDL

    assert_equal '3.5d', root.resolve('BASE').value
    assert_equal '7d', root.resolve('DOUBLED').value
  end

  def test_result_is_checked_against_declared_fixed_type
    root = parse_idl(<<~IDL)
      typedef fixed<5,2> Amount;
      const Amount TOTAL = 1.5d + 2.25d;
    IDL
    assert_equal '3.75d', root.resolve('TOTAL').value

    error = assert_raises(IDL::ParseError) do
      parse_idl(<<~IDL)
        typedef fixed<3,2> Small;
        const Small TOO_LARGE = 9.5d + 1d;
      IDL
    end
    assert_match(/fixed<3,2>/, error.message)
  end

  def test_rejects_mixing_fixed_and_floating_point
    error = assert_raises(IDL::ParseError) { parse_idl('const fixed X = 1.5d + 1.5;') }
    assert_match(/fixed point and floating point/, error.message)
  end

  def test_rejects_division_by_zero
    assert_raises(IDL::ParseError) { parse_idl('const fixed X = 1d / 0d;') }
  end
end
