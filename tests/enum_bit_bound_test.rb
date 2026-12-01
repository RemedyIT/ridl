require 'minitest/autorun'
require 'ridl/runner'
require 'ridl/require'
require_relative '../ridlbe/test/config'

class EnumBitBoundTest < Minitest::Test
  def parse_idl(idl)
    parser = IDL::Parser.new(idlversion: 4, ignore_pidl: true)
    parser.parse(idl)
    parser.instance_variable_get(:@d).root
  end

  def test_accepts_enumerators_that_fit
    root = parse_idl(<<~IDL)
      @bit_bound(1) enum E1 { a1, b1 };
      @bit_bound(2) enum E2 { a2, b2, c2, d2 };
      enum E32 { a32, b32, c32 };
    IDL

    assert_equal 1, root.resolve('E1').bitbound_bits
    assert_equal 2, root.resolve('E2').bitbound_bits
    assert_equal 32, root.resolve('E32').bitbound_bits
  end

  def test_rejects_enumerators_that_do_not_fit
    error = assert_raises(IDL::ParseError) { parse_idl('@bit_bound(1) enum E { e1, e2, e3 };') }
    assert_match(/3 enumerators of E do not fit in bit_bound 1/, error.message)

    names = (1..257).map { |i| "v#{i}" }.join(', ')
    error = assert_raises(IDL::ParseError) { parse_idl("@bit_bound(8) enum E { #{names} };") }
    assert_match(/257 enumerators of E do not fit in bit_bound 8/, error.message)
  end
end
