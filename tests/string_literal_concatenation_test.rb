require 'minitest/autorun'
require 'ridl/runner'
require 'ridl/require'
require_relative '../ridlbe/test/config'

class StringLiteralConcatenationTest < Minitest::Test
  def parse_idl(idl)
    parser = IDL::Parser.new(idlversion: 3, ignore_pidl: true)
    parser.parse(idl)
    parser.instance_variable_get(:@d).root
  end

  def test_adjacent_string_literals_are_concatenated
    root = parse_idl(<<~'IDL')
      const string TWO = "ab" "cd";
      const string THREE = "a"
                           "b"
                           "c";
      const string ESCAPED = "x\t" "\ny";
      typedef string<4> Name;
      const Name BOUNDED = "ab" "cd";
    IDL

    assert_equal 'abcd', root.resolve('TWO').value
    assert_equal 'abc', root.resolve('THREE').value
    assert_equal "x\t\ny", root.resolve('ESCAPED').value
    assert_equal 'abcd', root.resolve('BOUNDED').value
  end

  def test_adjacent_wide_string_literals_are_concatenated
    root = parse_idl('const wstring W = L"ab" L"cd";')
    assert_equal [[:char, 'ab'], [:char, 'cd']], root.resolve('W').value
  end

  def test_concatenation_respects_string_bound
    error = assert_raises(IDL::ParseError) { parse_idl('typedef string<3> Tiny; const Tiny S = "ab" "cd";') }
    assert_match(/abcd/, error.message)
  end

  def test_single_string_literals_are_unchanged
    root = parse_idl(<<~IDL)
      const string S = "single";
      interface I {
        void f() context ("a", "b");
      };
      typeid I "IDL:x/I:1.0";
    IDL

    assert_equal 'single', root.resolve('S').value
    assert_equal %w[a b], root.resolve('I').resolve('f').context
    assert_equal 'IDL:x/I:1.0', root.resolve('I').repository_id
  end
end
