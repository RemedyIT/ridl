require 'minitest/autorun'
require 'ridl/runner'
require 'ridl/require'
require_relative '../ridlbe/test/config'

class PorttypeExpansionTest < Minitest::Test
  IDL_SOURCE = <<~IDL
    interface Control {};

    porttype ControlPorts {
      provides Control endpoint;
      uses Control single;
      uses multiple Control observers;
    };

    component Worker {
      port ControlPorts group;
      mirrorport ControlPorts mirrored;
    };

    connector Link {
      port ControlPorts group;
      mirrorport ControlPorts mirrored;
    };
  IDL

  def root
    parser = IDL::Parser.new(idlversion: 3, ignore_pidl: true)
    parser.parse(IDL_SOURCE)
    parser.instance_variable_get(:@d).root
  end

  def expanded_ports(owner)
    owner.ports.each_with_object({}) { |p, map| map[p.name.to_s] = [p.porttype, p.multiple?] }
  end

  def expected_ports
    {
      'group_endpoint' => [:facet, false],
      'group_single' => [:receptacle, false],
      'group_observers' => [:receptacle, true],
      'mirrored_endpoint' => [:receptacle, false],
      'mirrored_single' => [:facet, false],
      'mirrored_observers' => [:facet, false]
    }
  end

  def test_component_port_keeps_multiple_receptacle
    assert_equal expected_ports, expanded_ports(root.resolve('Worker'))
  end

  def test_connector_port_keeps_multiple_receptacle
    assert_equal expected_ports, expanded_ports(root.resolve('Link'))
  end
end
