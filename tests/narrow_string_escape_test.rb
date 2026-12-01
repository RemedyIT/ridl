require 'minitest/autorun'
require 'ridl/runner'
require 'ridl/require'
require_relative '../ridlbe/test/config'

class NarrowStringEscapeTest < Minitest::Test
  def parse_idl(idl)
    parser = IDL::Parser.new(idlversion: 3, ignore_pidl: true)
    parser.parse(idl)
    parser.instance_variable_get(:@d).root
  end

  def test_accepts_8_bit_escapes
    root = parse_idl(<<~'IDL')
      const string S = "\101\x42\u0043\377\xff";
    IDL

    assert_equal [65, 66, 67, 255, 255], root.resolve('S').value.codepoints
  end

  def test_rejects_escapes_above_255
    { '"\u1234"' => 4660, '"\777"' => 511, '"a\u0100b"' => 256 }.each do |literal, code|
      error = assert_raises(IDL::ParseError, literal) { parse_idl("const string S = #{literal};") }
      assert_match(/escape sequence for character #{code} cannot be used in a string literal/, error.message, literal)
    end
  end

  def test_wide_strings_accept_unicode_escapes
    root = parse_idl('const wstring W = L"\u1234";')
    assert_equal [[:hex4, '1234']], root.resolve('W').value
  end
end
