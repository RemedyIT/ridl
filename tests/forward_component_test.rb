require 'minitest/autorun'
require 'ridl/runner'
require 'ridl/require'
require_relative '../ridlbe/test/config'

class ForwardComponentTest < Minitest::Test
  def parse_idl(idl)
    parser = IDL::Parser.new(idlversion: 3, ignore_pidl: true)
    parser.parse(idl)
    parser.instance_variable_get(:@d).root
  end

  def test_forward_declared_component_can_be_defined
    root = parse_idl(<<~IDL)
      interface Control {};
      component Worker;
      component Worker supports Control {
        provides Control endpoint;
      };
      home WorkerHome manages Worker {};
    IDL

    worker = root.resolve('Worker')
    assert_kind_of IDL::AST::Component, worker
    assert worker.is_defined?
    assert_equal ['endpoint'], worker.ports.map { |p| p.name.to_s }
    assert_same worker, root.resolve('WorkerHome').component
  end

  def test_forward_declared_component_in_module
    root = parse_idl(<<~IDL)
      module M {
        component Worker;
        component Worker {};
        component Worker;
      };
    IDL

    assert root.resolve('M').resolve('Worker').is_defined?
  end

  def test_forward_declared_component_in_reopened_module
    root = parse_idl(<<~IDL)
      module M {
        component Worker;
      };
      module M {
        component Worker {};
      };
    IDL

    assert root.resolve('M').resolve('Worker').is_defined?
  end

  def test_component_defined_twice_is_rejected
    error = assert_raises(IDL::ParseError) do
      parse_idl(<<~IDL)
        component Worker;
        component Worker {};
        component Worker {};
      IDL
    end
    assert_match(/already defined/, error.message)
  end
end
