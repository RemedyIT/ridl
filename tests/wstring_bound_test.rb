require 'minitest/autorun'
require 'ridl/runner'
require 'ridl/require'
require_relative '../ridlbe/test/config'

class WStringBoundTest < Minitest::Test
  def parse_idl(idl)
    parser = IDL::Parser.new(idlversion: 3, ignore_pidl: true)
    parser.parse(idl)
    parser.instance_variable_get(:@d).root
  end

  def test_accepts_wide_strings_within_bound
    root = parse_idl(<<~'IDL')
      typedef wstring<3> W3;
      const W3 EXACT = L"abc";
      const W3 SHORTER = L"a";
      const W3 ESCAPES = L"a\n\x41";
      typedef wstring<2> W2;
      const W2 UNICODE = L"\u1234\u5678";
    IDL

    assert_equal [[:char, 'abc']], root.resolve('EXACT').value
    assert_equal 3, IDL::Type::WString.char_count(root.resolve('ESCAPES').value)
  end

  def test_rejects_wide_strings_exceeding_bound
    ['L"abc"', 'L"a\n\x41"', 'L"\u1234\u5678\u9abc"'].each do |literal|
      assert_raises(IDL::ParseError, literal) { parse_idl("typedef wstring<2> W2; const W2 W = #{literal};") }
    end
  end
end
