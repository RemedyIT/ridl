require 'minitest/autorun'
require 'ridl/runner'
require 'ridl/require'
require_relative '../ridlbe/test/config'

class SupportsTest < Minitest::Test
  def root
    parser = IDL::Parser.new(idlversion: 3, ignore_pidl: true)
    parser.parse(<<~IDL)
      interface Base {};
      interface Derived : Base {};
      interface Other {};

      component Worker supports Derived {};
      component SubWorker : Worker {};
      home WorkerHome supports Derived manages Worker {};

      porttype Ports {
        provides Base endpoint;
      };

      connector Link {
        port Ports group;
      };
    IDL
    parser.instance_variable_get(:@d).root
  end

  def test_component_supports_interface_and_its_ancestors
    r = root
    worker = r.resolve('Worker')
    assert worker.supports?(r.resolve('Derived'))
    assert worker.supports?(r.resolve('Base'))
    refute worker.supports?(r.resolve('Other'))
  end

  def test_derived_component_supports_through_its_base
    r = root
    sub = r.resolve('SubWorker')
    assert sub.supports?(r.resolve('Derived'))
    assert sub.supports?(r.resolve('Base'))
    refute sub.supports?(r.resolve('Other'))
  end

  def test_home_supports_interface_and_its_ancestors
    r = root
    home = r.resolve('WorkerHome')
    assert home.supports?(r.resolve('Derived'))
    assert home.supports?(r.resolve('Base'))
    refute home.supports?(r.resolve('Other'))
  end

  def test_connector_supports_no_interfaces
    r = root
    refute r.resolve('Link').supports?(r.resolve('Base'))
  end
end
