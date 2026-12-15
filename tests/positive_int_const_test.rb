require 'minitest/autorun'
require 'ridl/runner'
require 'ridl/require'
require_relative '../ridlbe/test/config'

class PositiveIntConstTest < Minitest::Test
  def parse_idl(idl)
    parser = IDL::Parser.new(idlversion: 3, ignore_pidl: true)
    parser.parse(idl)
    parser.instance_variable_get(:@d).root
  end

  def test_accepts_integer_bounds
    root = parse_idl(<<~IDL)
      const unsigned long N = 4;
      typedef long Arr[3][N];
      typedef string<N> Str;
      typedef sequence<long, 8> Seq;
    IDL

    assert_equal [3, 4], root.resolve('Arr').idltype.sizes
    assert_equal 4, root.resolve('Str').idltype.size
    assert_equal 8, root.resolve('Seq').idltype.size
  end

  def test_rejects_character_bounds
    ["typedef long Arr['a'];",
     "typedef string<'a'> Str;",
     "typedef sequence<long, 'a'> Seq;",
     "const char C = 'a'; typedef long Arr[C];"].each do |idl|
      error = assert_raises(IDL::ParseError, idl) { parse_idl(idl) }
      assert_match(/must be integer: character value 97/, error.message, idl)
    end
  end

  def test_rejects_enumerator_bounds
    error = assert_raises(IDL::ParseError) do
      parse_idl('enum Color { red, green }; typedef long Arr[green];')
    end
    assert_match(/must be integer: enumerator green/, error.message)
  end
end
