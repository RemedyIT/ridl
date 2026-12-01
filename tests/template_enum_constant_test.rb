require 'minitest/autorun'
require 'ridl/runner'
require 'ridl/require'
require_relative '../ridlbe/test/config'

class TemplateEnumConstantTest < Minitest::Test
  def parse(src)
    parser = IDL::Parser.new(idlversion: 4, ignore_pidl: true)
    parser.parse(src)
    parser.instance_variable_get(:@d).root
  end

  def test_constant_of_template_enum_parameter_type
    root = parse(<<~IDL)
      enum Col { red, green };
      module T<enum E, const E V> {
        const E C = V;
      };
      module T<Col, green> TC;
    IDL

    c = root.resolve('TC').resolve('C')
    assert_equal 1, c.value
    assert_equal 'Col', c.idltype.typename
  end

  def test_template_enum_parameter_as_union_label
    root = parse(<<~IDL)
      enum Col { red, green };
      module T<enum E, const E V> {
        union U switch (E) {
          case V: long x;
        };
      };
      module T<Col, green> TC;
    IDL

    u = root.resolve('TC').resolve('U')
    assert_equal [[1]], u.members.map { |m| m.labels.map(&:value) }
  end

  def test_rejects_out_of_range_value_for_template_enum_parameter
    err = assert_raises(IDL::ParseError) do
      parse(<<~IDL)
        enum Col { red, green };
        module T<enum E, const E V> {
          const E C = V;
        };
        module T<Col, 5> TC;
      IDL
    end
    assert_match(/cannot narrow/, err.message)
  end
end
