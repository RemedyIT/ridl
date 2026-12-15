require 'minitest/autorun'
require 'ridl/runner'
require 'ridl/require'
require_relative '../ridlbe/test/config'

class CharIntegerConstantTest < Minitest::Test
  def parse_idl(idl)
    parser = IDL::Parser.new(idlversion: 3, ignore_pidl: true)
    parser.parse(idl)
    parser.instance_variable_get(:@d).root
  end

  def test_accepts_matching_constants
    root = parse_idl(<<~'IDL')
      const char C = 'a';
      const char ESC = '\101';
      const char COPY = C;
      const long L = 97;
      const octet O = 7;
      const long FROM_CONST = L;
    IDL

    assert_equal 97, root.resolve('C').value
    assert_equal 65, root.resolve('ESC').value
    assert_equal 97, root.resolve('COPY').value
    assert_equal 97, root.resolve('L').value
  end

  def test_rejects_integer_for_char_constant
    error = assert_raises(IDL::ParseError) { parse_idl('const char C = 65;') }
    assert_match(/65 is not a character value/, error.message)

    assert_raises(IDL::ParseError) { parse_idl('const long L = 65; const char C = L;') }
  end

  def test_rejects_char_for_integer_constant
    error = assert_raises(IDL::ParseError) { parse_idl("const long L = 'a';") }
    assert_match(/character value 97 cannot be used/, error.message)

    assert_raises(IDL::ParseError) { parse_idl("const octet O = 'a';") }
    assert_raises(IDL::ParseError) { parse_idl("const char C = 'a'; const long L = C;") }
  end

  def test_union_labels_must_match_discriminator
    root = parse_idl(<<~IDL)
      union CU switch (char) { case 'a': long a; case 'b': long b; };
      union LU switch (long) { case 1: long a; case 2: long b; };
    IDL
    assert_equal [97, 98], root.resolve('CU').members.map { |m| m.labels.first.value }

    assert_raises(IDL::ParseError) { parse_idl("union U switch (long) { case 'a': long a; };") }
    assert_raises(IDL::ParseError) { parse_idl('union U switch (char) { case 97: long a; };') }
  end
end
