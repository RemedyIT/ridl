require 'minitest/autorun'
require 'ridl/runner'
require 'ridl/require'
require_relative '../ridlbe/test/config'

class UnionDiscriminatorTest < Minitest::Test
  def union_for(type, labels, extra = '', declarations = '')
    cases = labels.map { |label| "case #{label}:" }.join(' ')
    parse_idl("#{declarations} union U switch (#{type}) { #{cases} long a; #{extra} };", 4).resolve('U')
  end

  def test_small_discriminator_domains
    bytes = (0..255).to_a
    [
      ['int8', (-128..127).to_a, -128, 127],
      ['uint8', bytes, 0, 255],
      ['octet', bytes, 0, 255],
      ['char', bytes.map { |n| format("'\\%03o'", n) }, 0, 255],
      ['boolean', %w[FALSE TRUE], false, true],
      ['E', %w[first middle last], 0, 2, 'enum E { first, middle, last };']
    ].each do |type, labels, min, max, declarations|
      assert_equal min, union_for(type, labels.drop(1), '', declarations).default_label.value, type
      assert_equal max, union_for(type, labels.take(labels.length - 1), '', declarations).default_label.value, type
      assert_nil union_for(type, labels, '', declarations).default_label, type
      error = assert_raises(IDL::ParseError) { union_for(type, labels, 'default: long b;', declarations) }
      assert_match(/default.*superfluous/, error.message, type)
    end
  end

  def test_integer_discriminator_bounds
    [
      ['int8', 8, true], ['uint8', 8, false], ['octet', 8, false],
      ['short', 16, true], ['unsigned short', 16, false],
      ['long', 32, true], ['unsigned long', 32, false],
      ['long long', 64, true], ['unsigned long long', 64, false]
    ].each do |type, bits, signed|
      size = 1 << bits
      min = signed ? -(size / 2) : 0
      max = min + size - 1
      union = union_for(type, [min, max])
      discriminator = union.switchtype
      assert_equal min, discriminator.min, type
      assert_equal max, discriminator.max, type
      assert_equal size, discriminator.range_length, type
      assert_equal min + 1, union.default_label.value, type
      [min - 1, max + 1].each do |outside|
        refute discriminator.in_range?(outside), type
        assert_raises(IDL::ParseError) { union_for(type, [outside]) }
      end
    end
  end

  def parse_idl(idl, idlversion)
    parser = IDL::Parser.new(idlversion: idlversion, ignore_pidl: true)
    parser.parse(idl)
    parser.instance_variable_get(:@d).root
  end

  def test_octet_discriminator_requires_idl4
    error = assert_raises(IDL::ParseError) do
      parse_idl('union U switch (octet) { case 1: long a; };', 3)
    end
    assert_match(/union with octet discriminator type is only supported with IDL4 or newer/, error.message)
  end

  def test_wchar_discriminator_requires_idl4
    error = assert_raises(IDL::ParseError) do
      parse_idl("union U switch (wchar) { case L'a': long a; };", 3)
    end
    assert_match(/union with wchar discriminator type is only supported with IDL4 or newer/, error.message)
  end

  def test_octet_and_wchar_discriminators_with_idl4
    root = parse_idl(<<~IDL, 4)
      union O switch (octet) { case 1: long a; };
      union W switch (wchar) { case L'a': long a; };
    IDL

    assert_kind_of IDL::Type::Octet, root.resolve('O').switchtype
    assert_kind_of IDL::Type::WChar, root.resolve('W').switchtype
    assert_nil root.resolve('W').default_label
  end
end
