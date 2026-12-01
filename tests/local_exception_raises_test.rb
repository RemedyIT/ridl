require 'minitest/autorun'
require 'ridl/runner'
require 'ridl/require'
require_relative '../ridlbe/test/config'

class LocalExceptionRaisesTest < Minitest::Test
  PREFIX = <<~IDL.freeze
    local interface L {};
    exception LocalEx { L ref; };
    exception RemoteEx { long code; };
  IDL

  def parse_idl(idl)
    parser = IDL::Parser.new(idlversion: 3, ignore_pidl: true)
    parser.parse(PREFIX + idl)
    parser.instance_variable_get(:@d).root
  end

  def test_allowed_raises
    root = parse_idl(<<~IDL)
      interface I { void f() raises (RemoteEx); attribute long attr1 getraises (RemoteEx); };
      local interface J { void f() raises (LocalEx); attribute long attr1 setraises (LocalEx); };
    IDL

    assert_equal 1, root.resolve('J').resolve('f').raises.size
  end

  def test_rejects_local_exception_on_unconstrained_interface
    {
      'interface I { void f() raises (LocalEx); };' => 'IDL::AST::Operation I::f',
      'interface I { readonly attribute long attr1 raises (LocalEx); };' => 'IDL::AST::Attribute I::attr1',
      'interface I { attribute long attr1 getraises (LocalEx); };' => 'IDL::AST::Attribute I::attr1',
      'interface I { attribute long attr1 setraises (LocalEx); };' => 'IDL::AST::Attribute I::attr1'
    }.each do |idl, owner|
      error = assert_raises(IDL::ParseError, idl) { parse_idl(idl) }
      assert_match(/Local type LocalEx not allowed in raises of #{Regexp.escape(owner)} of unrestricted interface/, error.message, idl)
    end
  end
end
