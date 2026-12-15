require 'minitest/autorun'
require 'ridl/runner'
require 'ridl/require'
require_relative '../ridlbe/test/config'

class OctalLiteralTest < Minitest::Test
  def parse_idl(idl)
    parser = IDL::Parser.new(idlversion: 3, ignore_pidl: true)
    parser.parse(idl)
    parser.instance_variable_get(:@d).root
  end

  def test_octal_literals
    root = parse_idl(<<~IDL)
      const long ZERO = 0;
      const long OCT = 017;
      const long HEX = 0x1F;
      const double LEADING_ZERO = 08.5;
    IDL

    assert_equal 0, root.resolve('ZERO').value
    assert_equal 15, root.resolve('OCT').value
    assert_equal 31, root.resolve('HEX').value
    assert_in_delta 8.5, root.resolve('LEADING_ZERO').value
  end

  def test_rejects_invalid_octal_literal
    %w[08 09 0789].each do |literal|
      error = assert_raises(IDL::ParseError, literal) { parse_idl("const long X = #{literal};") }
      assert_match(/decimal literal starting with '0' should be octal \('0'..'7' only\): #{literal}/, error.message)
    end
  end
end
