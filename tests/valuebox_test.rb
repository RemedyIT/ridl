require 'minitest/autorun'
require 'ridl/runner'
require 'ridl/require'
require_relative '../ridlbe/test/config'

class ValueboxTest < Minitest::Test
  def parse_idl(idl)
    parser = IDL::Parser.new(idlversion: 3, ignore_pidl: true)
    parser.parse(idl)
    parser.instance_variable_get(:@d).root
  end

  def test_accepts_boxed_types
    root = parse_idl(<<~IDL)
      struct S { long a; };
      typedef sequence<long> LongSeq;
      valuetype BoxedLong long;
      valuetype BoxedStruct S;
      valuetype BoxedSeq LongSeq;
    IDL

    assert_kind_of IDL::AST::Valuebox, root.resolve('BoxedStruct')
  end

  def test_rejects_boxed_valuetype
    error = assert_raises(IDL::ParseError) do
      parse_idl('valuetype V { public long a; }; valuetype B V;')
    end
    assert_match(/boxing valuetype V in Valuebox B not allowed/, error.message)
  end

  def test_rejects_boxed_eventtype
    error = assert_raises(IDL::ParseError) do
      parse_idl('eventtype E { public long a; }; valuetype B E;')
    end
    assert_match(/boxing valuetype E in Valuebox B not allowed/, error.message)
  end
end
