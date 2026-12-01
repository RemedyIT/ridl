require 'minitest/autorun'
require 'ridl/runner'
require 'ridl/require'
require_relative '../ridlbe/test/config'

class UndefTest < Minitest::Test
  def value_after(undef_line)
    parser = IDL::Parser.new(idlversion: 3, ignore_pidl: true)
    parser.parse("#define A 1\n#{undef_line}\n#ifdef A\nconst long X = 1;\n#else\nconst long X = 2;\n#endif\n")
    parser.instance_variable_get(:@d).root.resolve('X').value
  end

  def test_undef
    assert_equal 2, value_after('#undef A')
  end

  def test_undef_with_trailing_whitespace
    assert_equal 2, value_after("#undef A  \t")
  end

  def test_undef_with_comment
    assert_equal 2, value_after('#undef A // no longer needed')
    assert_equal 2, value_after('#undef A /* no longer needed */')
  end

  def test_undef_of_other_macro
    assert_equal 1, value_after('#undef B')
  end

  def test_undef_without_name
    assert_raises(IDL::ParseError) { value_after('#undef') }
  end
end
