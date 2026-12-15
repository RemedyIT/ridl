require 'minitest/autorun'
require 'ridl/runner'
require 'ridl/require'
require_relative '../ridlbe/test/config'

class BitBoundTest < Minitest::Test
  def parse_idl(idl)
    parser = IDL::Parser.new(idlversion: 4, ignore_pidl: true)
    parser.parse(idl)
    parser.instance_variable_get(:@d).root
  end

  def test_rejects_zero_bit_bound
    { 'enum E { e1 };' => 'E', 'bitmask BM { m1 };' => 'BM' }.each do |decl, name|
      error = assert_raises(IDL::ParseError, decl) { parse_idl("@bit_bound(0) #{decl}") }
      assert_match(/Illegal zero bit_bound value for #{name}/, error.message)
    end
  end

  def test_rejects_negative_bit_bound
    { 'enum E { e1 };' => 'E', 'bitmask BM { m1 };' => 'BM' }.each do |decl, name|
      error = assert_raises(IDL::ParseError, decl) { parse_idl("@bit_bound(-1) #{decl}") }
      assert_match(/Illegal negative bit_bound -1 value for #{name}/, error.message)
    end
  end

  def test_accepts_valid_bit_bound
    root = parse_idl(<<~IDL)
      @bit_bound(8) enum E { e1, e2 };
      @bit_bound(16) bitmask BM { m1, m2 };
    IDL

    assert_equal 8, root.resolve('E').bitbound_bits
    assert_equal 16, root.resolve('BM').bitbound_bits
  end
end
