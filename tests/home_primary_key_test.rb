require 'minitest/autorun'
require 'ridl/runner'
require 'ridl/require'
require_relative '../ridlbe/test/config'

class HomePrimaryKeyTest < Minitest::Test
  def parse_idl(idl)
    parser = IDL::Parser.new(idlversion: 3, ignore_pidl: true)
    parser.parse("interface Iface {};\ncomponent Comp {};\n" + idl)
    parser.instance_variable_get(:@d).root
  end

  def test_accepts_valid_primary_keys
    root = parse_idl(<<~IDL)
      struct Part { long a; string b; };
      typedef sequence<Part> Parts;
      abstract valuetype KeyBase {};
      valuetype BaseKey { public long id; };
      valuetype Key : BaseKey, KeyBase { public string name; public Parts items; };
      home H manages Comp primarykey Key {};
    IDL

    assert_equal 'Key', root.resolve('H').primarykey.name
  end

  def test_rejects_abstract_primary_key
    error = assert_raises(IDL::ParseError) do
      parse_idl('abstract valuetype Key {}; home H manages Comp primarykey Key {};')
    end
    assert_match(/primary key Key of IDL::AST::Home H cannot be an abstract valuetype/, error.message)
  end

  def test_rejects_private_state_member
    error = assert_raises(IDL::ParseError) do
      parse_idl('valuetype Key { private long id; }; home H manages Comp primarykey Key {};')
    end
    assert_match(/cannot have private state member Key::id/, error.message)
  end

  def test_rejects_interface_references
    ['valuetype Key { public Iface ref; };',
     'valuetype Key { public Object ref; };',
     'struct Holder { Iface ref; }; valuetype Key { public Holder h; };',
     'typedef sequence<Iface> Ifaces; valuetype Key { public Ifaces refs; };',
     'valuetype BaseKey { public Iface ref; }; valuetype Key : BaseKey { public long id; };'].each do |key|
      error = assert_raises(IDL::ParseError, key) do
        parse_idl("#{key}\nhome H manages Comp primarykey Key {};")
      end
      assert_match(/containing an interface reference/, error.message, key)
    end
  end
end
