require 'minitest/autorun'
require 'ridl/runner'
require 'ridl/require'
require_relative '../ridlbe/test/config'

class ConstantTypeTest < Minitest::Test
  def parse_idl(idl, idlversion = 3)
    parser = IDL::Parser.new(idlversion: idlversion, ignore_pidl: true)
    parser.parse(idl)
    parser.instance_variable_get(:@d).root
  end

  def test_accepts_constant_types
    root = parse_idl(<<~IDL)
      enum Color { red, green };
      typedef long Count;
      typedef string<8> Name;
      typedef fixed<5,2> Amount;
      const long L = 1;
      const unsigned long long ULL = 2;
      const octet O = 3;
      const char C = 'c';
      const wchar W = L'w';
      const boolean B = TRUE;
      const float F = 1.5;
      const double D = 2.5;
      const long double LD = 3.5;
      const fixed X = 1.25d;
      const string S = "s";
      const wstring WS = L"ws";
      const Color E = green;
      const Count TL = 4;
      const Name TN = "name";
      const Amount TA = 1.25d;
    IDL

    assert_equal 4, root.resolve('TL').value
  end

  def test_accepts_idl4_integer_types
    root = parse_idl('const int8 I8 = -1; const uint8 U8 = 1; const int64 I64 = 5;', 4)
    assert_equal(-1, root.resolve('I8').value)
  end

  def test_rejects_other_types
    {
      'interface I {}; const I C = 1;' => 'I',
      'struct S { long a; }; const S C = 1;' => 'S',
      'union U switch (long) { case 1: long a; }; const U C = 1;' => 'U',
      'valuetype V {}; const V C = 1;' => 'V',
      'interface I {}; typedef I IT; const IT C = 1;' => 'IT'
    }.each do |idl, type|
      error = assert_raises(IDL::ParseError, idl) { parse_idl(idl) }
      assert_match(/type #{type} is not allowed for constant C/, error.message, idl)
    end
  end
end
