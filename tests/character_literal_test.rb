require 'minitest/autorun'
require 'ridl/runner'
require 'ridl/require'
require_relative '../ridlbe/test/config'

class CharacterLiteralTest < Minitest::Test
  def parse_idl(idl)
    parser = IDL::Parser.new(idlversion: 3, ignore_pidl: true)
    parser.parse(idl)
    parser.instance_variable_get(:@d).root
  end

  def test_simple_escape_sequences
    root = parse_idl(<<~'IDL')
      const char NL = '\n';
      const char TAB = '\t';
      const char VT = '\v';
      const char BS = '\b';
      const char CR = '\r';
      const char FF = '\f';
      const char BEL = '\a';
    IDL

    { 'NL' => 10, 'TAB' => 9, 'VT' => 11, 'BS' => 8, 'CR' => 13, 'FF' => 12, 'BEL' => 7 }.each do |name, code|
      assert_equal code, root.resolve(name).value, name
    end
  end

  def test_other_escape_sequences
    root = parse_idl(<<~'IDL')
      const char BACKSLASH = '\\';
      const char QUOTE = '\'';
      const char DQUOTE = '\"';
      const char QUESTION = '\?';
      const char OCTAL = '\101';
      const char HEX = '\x41';
      const char PLAIN = 'A';
    IDL

    { 'BACKSLASH' => 92, 'QUOTE' => 39, 'DQUOTE' => 34, 'QUESTION' => 63,
      'OCTAL' => 65, 'HEX' => 65, 'PLAIN' => 65 }.each do |name, code|
      assert_equal code, root.resolve(name).value, name
    end
  end

  def test_escape_sequences_as_union_labels
    root = parse_idl(<<~'IDL')
      union U switch (char) {
        case '\n': long newline;
        case '\t': string tab;
      };
    IDL

    labels = root.resolve('U').members.map { |m| m.labels.first.value }
    assert_equal [10, 9], labels
  end

  def test_escape_sequences_in_strings_are_unchanged
    root = parse_idl(<<~'IDL')
      const string S = "a\tb\nc\\d\x41";
    IDL

    assert_equal "a\tb\nc\\dA", root.resolve('S').value
  end
end
