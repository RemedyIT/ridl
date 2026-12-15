require 'minitest/autorun'
require 'ridl/runner'
require 'ridl/require'
require_relative '../ridlbe/test/config'

class DuplicateRaisesTest < Minitest::Test
  def parse_idl(idl)
    parser = IDL::Parser.new(idlversion: 3, ignore_pidl: true)
    parser.parse("exception X {};\nexception Y {};\n" + idl)
    parser.instance_variable_get(:@d).root
  end

  def test_accepts_distinct_exceptions
    root = parse_idl(<<~IDL)
      interface I {
        void f() raises (X, Y);
        attribute long a getraises (X, Y) setraises (Y, X);
      };
      valuetype V { public long amount; factory make() raises (X, Y); };
    IDL

    assert_equal 2, root.resolve('I').resolve('f').raises.size
  end

  def test_rejects_duplicates
    {
      'interface I { void f() raises (X, Y, X); };' => 'IDL::AST::Operation I::f',
      'interface I { readonly attribute long a raises (X, X); };' => 'IDL::AST::Attribute I::a',
      'interface I { attribute long a getraises (Y, Y); };' => 'IDL::AST::Attribute I::a',
      'interface I { attribute long a setraises (X, X); };' => 'IDL::AST::Attribute I::a',
      'valuetype V { public long amount; factory make() raises (X, X); };' => 'IDL::AST::Initializer V::make'
    }.each do |idl, owner|
      error = assert_raises(IDL::ParseError, idl) { parse_idl(idl) }
      assert_match(/exception \w is listed more than once in raises declaration of #{Regexp.escape(owner)}/, error.message, idl)
    end
  end
end
