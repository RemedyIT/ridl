require 'minitest/autorun'
require 'ridl/runner'
require 'ridl/require'
require_relative '../ridlbe/test/config'

class PreprocessorExpressionTest < Minitest::Test
  def parse_idl(idl)
    parser = IDL::Parser.new(idlversion: 3, ignore_pidl: true)
    parser.parse(idl)
    parser.instance_variable_get(:@d).root
  end

  def test_valid_conditions
    root = parse_idl(<<~IDL)
      #define V 3
      #if V > 2 && defined(V)
      const long A = 1;
      #else
      const long A = 2;
      #endif
      #if V == 1
      const long B = 1;
      #elif (V * 2) == 6
      const long B = 2;
      #endif
    IDL

    assert_equal 1, root.resolve('A').value
    assert_equal 2, root.resolve('B').value
  end

  def test_invalid_if_expression_is_a_parse_error
    ['#if 1 +', '#if (1', '#if 1 2'].each do |line|
      error = assert_raises(IDL::ParseError, line) { parse_idl("#{line}\nconst long A = 1;\n#endif\n") }
      assert_match(/invalid preprocessor expression/, error.message, line)
    end
  end

  def test_invalid_elif_expression_is_a_parse_error
    error = assert_raises(IDL::ParseError) do
      parse_idl("#if 0\nconst long A = 1;\n#elif 1 *\nconst long A = 2;\n#endif\n")
    end
    assert_match(/invalid preprocessor expression/, error.message)
  end

  def test_no_debug_output_on_invalid_expression
    out, err = capture_io do
      assert_raises(IDL::ParseError) { parse_idl("#if 1 +\n#endif\n") }
    end
    # no debug output (exception inspect / backtrace) from RIDL; Ruby itself
    # may warn about the expression when warnings are enabled
    assert_empty out
    refute_match(/SyntaxError|:in [`']/, err)
  end
end
