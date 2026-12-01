require 'minitest/autorun'
require 'ridl/runner'
require 'ridl/require'
require_relative '../ridlbe/test/config'

class UnionDiscriminatorTest < Minitest::Test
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
