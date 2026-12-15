require 'minitest/autorun'
require 'ridl/runner'
require 'ridl/require'
require_relative '../ridlbe/test/config'

class EnumeratorOperationTest < Minitest::Test
  def parse_idl(idl)
    parser = IDL::Parser.new(idlversion: 3, ignore_pidl: true)
    parser.parse("enum Color { red, green };\n" + idl)
    parser.instance_variable_get(:@d).root
  end

  def test_enumerators_as_plain_values
    root = parse_idl(<<~IDL)
      const Color C = green;
      union U switch (Color) { case red: long a; case green: string b; };
    IDL

    assert_equal 1, root.resolve('C').value
  end

  def test_rejects_enumerators_in_operations
    {
      'const long X = green + 1;' => 'green',
      'const long X = 1 - red;' => 'red',
      'const long X = ~green;' => 'green',
      'const Color C = green; const long X = C * 2;' => 'C'
    }.each do |idl, name|
      error = assert_raises(IDL::ParseError, idl) { parse_idl(idl) }
      assert_match(/enumerator value #{name} cannot be used in an operation/, error.message, idl)
    end
  end
end
