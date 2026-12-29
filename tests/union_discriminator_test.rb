require 'minitest/autorun'
require 'ridl/runner'
require 'ridl/require'
require_relative '../ridlbe/test/config'

class UnionDiscriminatorTest < Minitest::Test
  def test_int8_default_label_at_end_of_range
    labels = (-128..126).map { |value| "case #{value}:" }.join(' ')
    partial = parse_idl("union U switch (int8) { #{labels} long a; };", 4)
    assert_equal 127, partial.resolve('U').default_label.value

    full = parse_idl("union U switch (int8) { #{labels} case 127: long a; };", 4)
    assert_nil full.resolve('U').default_label

    error = assert_raises(IDL::ParseError) do
      parse_idl("union U switch (int8) { #{labels} case 127: long a; default: long b; };", 4)
    end
    assert_match(/default.*superfluous/, error.message)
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
  end
end
