require 'minitest/autorun'
require 'ridl/runner'
require 'ridl/require'
require_relative '../ridlbe/test/config'

class MapLocalityTest < Minitest::Test
  def parse(src)
    parser = IDL::Parser.new(idlversion: 4, ignore_pidl: true)
    parser.parse(src)
    parser.instance_variable_get(:@d).root
  end

  def test_map_with_local_value_type_is_local
    err = assert_raises(IDL::ParseError) do
      parse('local interface L {}; typedef map<long, L> LM; interface I { void op(in LM p); };')
    end
    assert_includes err.message, 'Local type LM not allowed'
  end

  def test_map_with_local_key_type_is_local
    err = assert_raises(IDL::ParseError) do
      parse('local interface L {}; typedef map<L, long> LM; interface I { LM op(); };')
    end
    assert_includes err.message, 'Local type LM not allowed'
  end

  def test_map_locality
    root = parse(<<~IDL)
      local interface L {};
      typedef map<long, L> LocalMap;
      typedef map<long, string> RemoteMap;
      local interface J { void op(in LocalMap p); };
      interface I { RemoteMap op(); };
    IDL

    assert root.resolve('LocalMap').idltype.is_local?
    refute root.resolve('RemoteMap').idltype.is_local?
  end
end
