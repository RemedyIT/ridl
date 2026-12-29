require 'minitest/autorun'
require 'ridl/runner'
require 'ridl/require'
require_relative '../ridlbe/test/config'

class UnionDiscriminatorTypeTest < Minitest::Test
  def parse(src, idlversion = 4)
    parser = IDL::Parser.new(idlversion: idlversion, ignore_pidl: true)
    parser.parse(src)
    parser.instance_variable_get(:@d).root
  end

  def assert_rejected(src, message, idlversion = 4)
    err = assert_raises(IDL::ParseError) { parse(src, idlversion) }
    assert_includes err.message, message
  end

  def test_rejects_constant_as_discriminator
    assert_rejected('const short S = 1; union U switch (S) { case 1: long x; };',
                    'invalid discriminator for IDL::AST::Union U: IDL::AST::Const S is not a type')
  end

  def test_rejects_invalid_typedef_discriminators
    assert_rejected('typedef float F; union U switch (F) { default: long x; };',
                    'invalid discriminator type F (IDL::Type::Float) for IDL::AST::Union U')
    assert_rejected('typedef sequence<long> Q; union U switch (Q) { default: long x; };',
                    'invalid discriminator type Q (sequence<IDL::Type::Long>) for IDL::AST::Union U')
    assert_rejected('typedef string Q; union U switch (Q) { case 1: long x; };',
                    'invalid discriminator type Q (IDL::Type::String) for IDL::AST::Union U')
    assert_rejected('struct S { long a; }; union U switch (S) { default: long x; };',
                    'invalid discriminator type S (IDL::Type::Struct) for IDL::AST::Union U')
  end

  def test_rejects_invalid_template_instance_discriminator
    assert_rejected('module T<typename X> { union U switch (X) { default: long m; }; }; module T<float> TF;',
                    'invalid discriminator type IDL::Type::Float for IDL::AST::Union TF::U')
  end

  def test_typedef_octet_and_wchar_require_idl4
    assert_rejected('typedef octet O; union U switch (O) { case 1: long x; };',
                    'union with octet discriminator type is only supported with IDL4 or newer', 3)
    assert_rejected("typedef wchar W; union U switch (W) { case L'a': long x; };",
                    'union with wchar discriminator type is only supported with IDL4 or newer', 3)
  end

  def test_accepts_valid_discriminators
    root = parse(<<~IDL)
      typedef short S;
      typedef S S2;
      typedef long long LL;
      typedef boolean B;
      typedef char C;
      typedef octet O;
      typedef wchar W;
      enum E { A, Z };
      typedef E TE;
      union U1 switch (S2) { case 1: long x; };
      union U2 switch (LL) { case 1: long x; };
      union U3 switch (B) { case TRUE: long x; };
      union U4 switch (C) { case 'a': long x; };
      union U5 switch (O) { case 1: long x; };
      union U6 switch (W) { case L'a': long x; };
      union U7 switch (TE) { case A: long x; };
      module T<typename X> { union U switch (X) { default: long m; }; };
      module T<long> TL;
    IDL

    assert_equal 'S2', root.resolve('U1').switchtype.typename
    assert_instance_of IDL::Type::Long, root.resolve('TL').resolve('U').switchtype.resolved_type
  end
end
