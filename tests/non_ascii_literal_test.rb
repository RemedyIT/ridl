require 'minitest/autorun'
require 'ridl/runner'
require 'ridl/require'
require_relative '../ridlbe/test/config'

# IDL sources are read as UTF-8; IDL char and string values are 8-bit
# (ISO Latin-1) characters.
class NonAsciiLiteralTest < Minitest::Test
  def parse_idl(idl)
    parser = IDL::Parser.new(idlversion: 3, ignore_pidl: true)
    parser.parse(idl)
    parser.instance_variable_get(:@d).root
  end

  def test_latin1_characters
    root = parse_idl("const char C = '\u00e9'; const string S = \"caf\u00e9\";")
    assert_equal 0xe9, root.resolve('C').value
    assert_equal "caf\u00e9", root.resolve('S').value
  end

  def test_rejects_characters_beyond_latin1
    error = assert_raises(IDL::ParseError) { parse_idl("const char C = '\u1234';") }
    assert_match(/character U\+1234 cannot be used in a character literal/, error.message)

    error = assert_raises(IDL::ParseError) { parse_idl("const string S = \"a\u1234b\";") }
    assert_match(/character U\+1234 cannot be used in a string literal/, error.message)
  end

  def test_wide_literals_accept_characters_beyond_latin1
    root = parse_idl("const wstring W = L\u0022\u1234\u0022;")
    assert_equal [[:char, "\u1234"]], root.resolve('W').value
  end
end
