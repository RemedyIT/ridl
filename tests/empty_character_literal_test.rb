require 'minitest/autorun'
require 'ridl/runner'
require 'ridl/require'
require_relative '../ridlbe/test/config'

class EmptyCharacterLiteralTest < Minitest::Test
  def parse_idl(idl)
    parser = IDL::Parser.new(idlversion: 3, ignore_pidl: true)
    parser.parse(idl)
    parser.instance_variable_get(:@d).root
  end

  def test_rejects_empty_character_literal
    error = assert_raises(IDL::ParseError) { parse_idl("const char C = '';") }
    assert_match(/empty character literal/, error.message)
  end

  def test_rejects_empty_wide_character_literal
    error = assert_raises(IDL::ParseError) { parse_idl("const wchar W = L'';") }
    assert_match(/empty wide character literal/, error.message)
  end

  def test_rejects_empty_character_literal_as_union_label
    assert_raises(IDL::ParseError) do
      parse_idl("union U switch (char) { case '': long a; };")
    end
  end

  def test_accepts_single_character_literals
    root = parse_idl(<<~'IDL')
      const char C = 'a';
      const char NUL = '\0';
      const wchar W = L'w';
    IDL

    assert_equal 97, root.resolve('C').value
    assert_equal 0, root.resolve('NUL').value
    assert_equal [:char, 'w'], root.resolve('W').value
  end
end
