require 'minitest/autorun'
require 'ridl/runner'
require 'ridl/require'
require_relative '../ridlbe/test/config'

class TemplateBoundExpressionTest < Minitest::Test
  def parse(src)
    parser = IDL::Parser.new(idlversion: 4, ignore_pidl: true)
    parser.parse(src)
    parser.instance_variable_get(:@d).root
  end

  def test_instance_evaluates_bound_expressions
    root = parse(<<~IDL)
      module T<const long N> {
        typedef long A[N + 1][2];
        typedef sequence<long, N * 2> S;
        typedef map<long, long, N * 3> M;
        typedef string<N + 1> Str;
        typedef wstring<N + 2> WStr;
      };
      module T<4> T4;
    IDL

    t4 = root.resolve('T4')
    assert_equal [5, 2], t4.resolve('A').idltype.sizes
    assert_equal 8, t4.resolve('S').idltype.size
    assert_equal 12, t4.resolve('M').idltype.size
    assert_equal 5, t4.resolve('Str').idltype.size
    assert_equal 6, t4.resolve('WStr').idltype.size
  end

  def test_instance_with_plain_parameter_bounds
    root = parse(<<~IDL)
      module T<const long N> {
        typedef long A[N];
        typedef sequence<long, N> S;
        typedef wstring<N> WStr;
      };
      module T<4> T4;
    IDL

    t4 = root.resolve('T4')
    assert_equal [4], t4.resolve('A').idltype.sizes
    assert_equal 4, t4.resolve('S').idltype.size
    assert_equal 4, t4.resolve('WStr').idltype.size
  end

  def test_array_of_type_parameter_with_fixed_size
    root = parse(<<~IDL)
      module T<typename X> {
        typedef X A[3];
      };
      module T<long> TL;
    IDL

    a = root.resolve('TL').resolve('A').idltype
    assert_equal [3], a.sizes
    assert_instance_of IDL::Type::Long, a.basetype.resolved_type
  end

  def test_map_in_template_module
    root = parse(<<~IDL)
      module T<const long N> {
        typedef map<long, long> M;
      };
      module T<4> T4;
    IDL

    assert_nil root.resolve('T4').resolve('M').idltype.size
  end

  def test_rejects_non_positive_bound_on_instantiation
    err = assert_raises(IDL::ParseError) do
      parse(<<~IDL)
        module T<const long N> {
          typedef long A[N - 5];
        };
        module T<4> T4;
      IDL
    end
    assert_match(/must be positive integer: -1/, err.message)
  end
end
