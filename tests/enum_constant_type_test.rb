require 'minitest/autorun'
require 'ridl/runner'
require 'ridl/require'
require_relative '../ridlbe/test/config'

class EnumConstantTypeTest < Minitest::Test
  ENUMS = <<~IDL.freeze
    enum Color { red, green };
    enum Shape { circle, square };
  IDL

  def parse_idl(idl)
    parser = IDL::Parser.new(idlversion: 3, ignore_pidl: true)
    parser.parse(ENUMS + idl)
    parser.instance_variable_get(:@d).root
  end

  def test_accepts_enumerators_of_the_declared_enum
    root = parse_idl(<<~IDL)
      typedef Color Colour;
      const Color C1 = green;
      const Colour C2 = red;
      const Color C3 = C1;
      union U switch (Color) {
        case red: long a;
        case C1: string b;
      };
    IDL

    assert_equal 1, root.resolve('C1').value
    assert_equal 0, root.resolve('C2').value
    assert_equal 1, root.resolve('C3').value
    assert_equal [0, 1], root.resolve('U').members.map { |m| m.labels.first.value }
  end

  def test_rejects_enumerator_of_another_enum_in_constant
    error = assert_raises(IDL::ParseError) { parse_idl('const Color C = square;') }
    assert_match(/square is not an enumerator of enum Color/, error.message)
  end

  def test_rejects_constant_of_another_enum_type
    error = assert_raises(IDL::ParseError) do
      parse_idl('const Shape S = circle; const Color C = S;')
    end
    assert_match(/S is not an enumerator of enum Color/, error.message)
  end

  def test_rejects_integer_for_enum_constant
    error = assert_raises(IDL::ParseError) { parse_idl('const Color C = 1;') }
    assert_match(/1 is not an enumerator of enum Color/, error.message)
  end

  def test_rejects_enumerator_of_another_enum_as_union_label
    error = assert_raises(IDL::ParseError) do
      parse_idl('union U switch (Color) { case circle: long a; };')
    end
    assert_match(/circle is not an enumerator of enum Color/, error.message)
  end
end
