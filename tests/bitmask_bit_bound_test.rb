require 'minitest/autorun'
require 'ridl/runner'
require 'ridl/require'
require_relative '../ridlbe/test/config'

class BitmaskBitBoundTest < Minitest::Test
  def parse_idl(idl)
    parser = IDL::Parser.new(idlversion: 4, ignore_pidl: true)
    parser.parse(idl)
    parser.instance_variable_get(:@d).root
  end

  def test_default_bit_bound_is_32
    root = parse_idl('bitmask BM { m1, m2, m3 };')
    bitmask = root.resolve('BM')
    assert_equal 32, bitmask.bitbound_bits
    assert_kind_of IDL::Type::ULong, bitmask.bitbound
    assert_equal [0, 1, 2], bitmask.bitvalues.map(&:position)
  end

  def test_explicit_bit_bound_selects_type
    root = parse_idl(<<~IDL)
      @bit_bound(8) bitmask B8 { a8 };
      @bit_bound(16) bitmask B16 { a16 };
      @bit_bound(33) bitmask B33 { a33 };
    IDL

    assert_kind_of IDL::Type::UTinyShort, root.resolve('B8').bitbound
    assert_kind_of IDL::Type::UShort, root.resolve('B16').bitbound
    assert_kind_of IDL::Type::ULongLong, root.resolve('B33').bitbound
  end

  def test_rejects_more_values_than_bit_bound
    error = assert_raises(IDL::ParseError) { parse_idl('@bit_bound(2) bitmask BM { m1, m2, m3 };') }
    assert_match(/position 2 of bit value m3 must be between 0 and 1 \(bit_bound 2\) for BM/, error.message)

    values = (1..33).map { |i| "v#{i}" }.join(', ')
    assert_raises(IDL::ParseError) { parse_idl("bitmask BM { #{values} };") }
  end

  def test_positions
    root = parse_idl('@bit_bound(8) bitmask BM { @position(5) m1, m2, @position(0) m3 };')
    assert_equal [5, 6, 0], root.resolve('BM').bitvalues.map(&:position)

    error = assert_raises(IDL::ParseError) { parse_idl('@bit_bound(4) bitmask BM { @position(10) m1 };') }
    assert_match(/position 10 of bit value m1 must be between 0 and 3/, error.message)

    error = assert_raises(IDL::ParseError) { parse_idl('bitmask BM { @position(1) m1, @position(1) m2 };') }
    assert_match(/bit values m1 and m2 of BM have the same position 1/, error.message)
  end
end
