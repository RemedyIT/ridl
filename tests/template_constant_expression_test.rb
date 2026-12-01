require 'minitest/autorun'
require 'ridl/runner'
require 'ridl/require'
require_relative '../ridlbe/test/config'

class TemplateConstantExpressionTest < Minitest::Test
  def parse(src)
    parser = IDL::Parser.new(idlversion: 4, ignore_pidl: true)
    parser.parse(src)
    parser.instance_variable_get(:@d).root
  end

  def test_template_definition_with_parameter_expression
    root = parse(<<~IDL)
      module T<const long N> {
        const long M = N * 2;
        const long K = -N;
      };
    IDL

    t = root.resolve('T')
    assert_nil t.resolve('M').value
    assert_nil t.resolve('K').value
  end

  def test_instance_evaluates_parameter_expression
    root = parse(<<~IDL)
      module T<const long N> {
        const long M = N * 2;
        const long K = -N;
      };
      module T<4> T4;
    IDL

    t4 = root.resolve('T4')
    assert_equal 8, t4.resolve('M').value
    assert_equal(-4, t4.resolve('K').value)
  end

  def test_instance_checks_constant_type
    err = assert_raises(IDL::ParseError) do
      parse(<<~IDL)
        module T<const long N> {
          const short M = N * 100000;
        };
        module T<4> T4;
      IDL
    end
    assert_match(/400000 cannot narrow to IDL::Type::Short/, err.message)
  end
end
