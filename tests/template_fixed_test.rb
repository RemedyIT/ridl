require 'minitest/autorun'
require 'ridl/runner'
require 'ridl/require'
require_relative '../ridlbe/test/config'

class TemplateFixedTest < Minitest::Test
  def parse(src)
    parser = IDL::Parser.new(idlversion: 4, ignore_pidl: true)
    parser.parse(src)
    parser.instance_variable_get(:@d).root
  end

  def test_template_definition_with_fixed_parameters
    root = parse(<<~IDL)
      module T<const long N> {
        typedef fixed<N, 2> F;
      };
    IDL

    assert root.resolve('T').resolve('F').idltype.is_template?
  end

  def test_instance_evaluates_fixed_digits_and_scale
    root = parse(<<~IDL)
      module T<const long N, const long S> {
        typedef fixed<N, 2> F;
        typedef fixed<N + 1, S> G;
        struct X { G amount; };
      };
      module T<9, 3> T9;
    IDL

    t9 = root.resolve('T9')
    f = t9.resolve('F').idltype
    g = t9.resolve('G').idltype
    assert_equal [9, 2], [f.digits, f.scale]
    assert_equal [10, 3], [g.digits, g.scale]
    refute g.is_template?
  end

  def test_instance_checks_fixed_digits
    err = assert_raises(IDL::ParseError) do
      parse(<<~IDL)
        module T<const long N> {
          typedef fixed<N, 2> F;
        };
        module T<40> T40;
      IDL
    end
    assert_match(/significant digits for Fixed should be in the range 0-31/, err.message)
  end
end
