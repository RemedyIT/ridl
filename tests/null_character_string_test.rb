require 'minitest/autorun'
require 'ridl/runner'
require 'ridl/require'
require_relative '../ridlbe/test/config'

class NullCharacterStringTest < Minitest::Test
  def parse_idl(idl)
    parser = IDL::Parser.new(idlversion: 3, ignore_pidl: true)
    parser.parse(idl)
    parser.instance_variable_get(:@d).root
  end

  def test_rejects_null_character_in_string_literal
    ['"a\0b"', '"a\000"', '"\x00"', '"\x0"', '"\u0000"'].each do |literal|
      error = assert_raises(IDL::ParseError, literal) { parse_idl("const string S = #{literal};") }
      assert_match(/string literals cannot contain the null character/, error.message, literal)
    end
  end

  def test_rejects_null_character_in_wide_string_literal
    ['L"a\0b"', 'L"\x00"', 'L"\u0000"'].each do |literal|
      error = assert_raises(IDL::ParseError, literal) { parse_idl("const wstring W = #{literal};") }
      assert_match(/wide string literals cannot contain the null character/, error.message, literal)
    end
  end

  def test_accepts_other_escapes
    root = parse_idl(<<~'IDL')
      const string S = "a\001\x41\u0042\n";
      const wstring W = L"a\101\x42\u0043";
      const char NUL = '\0';
    IDL

    assert_equal "a\u0001AB\n", root.resolve('S').value
    assert_equal 0, root.resolve('NUL').value
  end
end
