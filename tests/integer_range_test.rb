require 'minitest/autorun'
require 'ridl/runner'
require 'ridl/require'
require_relative '../ridlbe/test/config'

class IntegerRangeTest < Minitest::Test
  RANGES = {
    IDL::Type::Octet => [0, 0xff],
    IDL::Type::UTinyShort => [0, 0xff],
    IDL::Type::UShort => [0, 0xffff],
    IDL::Type::ULong => [0, 0xffffffff],
    IDL::Type::ULongLong => [0, 0xffffffffffffffff],
    IDL::Type::Short => [-0x8000, 0x7fff],
    IDL::Type::Long => [-0x80000000, 0x7fffffff],
    IDL::Type::LongLong => [-0x8000000000000000, 0x7fffffffffffffff]
  }.freeze

  def test_min_and_max
    RANGES.each do |klass, (min, max)|
      type = klass.new
      assert_equal min, type.min, klass.name
      assert_equal max, type.max, klass.name
    end
  end

  def test_range_length
    RANGES.each do |klass, (min, max)|
      assert_equal max - min + 1, klass.new.range_length, klass.name
    end
  end

  def test_in_range_and_next_wrap_at_max
    RANGES.each do |klass, (min, max)|
      type = klass.new
      assert type.in_range?(max), klass.name
      refute type.in_range?(max + 1), klass.name
      refute type.in_range?(min - 1), klass.name
      assert_equal min, type.next(max), klass.name
    end
  end

  def test_union_default_label_for_signed_discriminator
    parser = IDL::Parser.new(idlversion: 3, ignore_pidl: true)
    parser.parse('union U switch (short) { case -32768: long a; default: long b; };')
    union = parser.instance_variable_get(:@d).root.resolve('U')
    assert_equal(-32767, union.default_label.value)
  end
end
