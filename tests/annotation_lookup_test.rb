require 'minitest/autorun'
require 'ridl/runner'
require 'ridl/require'
require_relative '../ridlbe/test/config'

class AnnotationLookupTest < Minitest::Test
  def parse_idl(idl)
    parser = IDL::Parser.new(idlversion: 4, ignore_pidl: true)
    parser.parse(idl)
    parser.instance_variable_get(:@d).root
  end

  def test_lookup_by_symbol_and_string
    root = parse_idl(<<~IDL)
      @range(min=0, max=10)
      struct S { long x; };
    IDL

    annotations = root.resolve('S').annotations
    assert_equal 1, annotations[:range].size
    assert_equal 1, annotations['range'].size
    found = []
    annotations.each_for_id('range') { |ann| found << ann.id }
    assert_equal [:range], found
    assert_empty annotations['unknown']
    assert_empty annotations[nil]
  end

  def test_extended_port_annotation_can_be_found
    root = parse_idl(<<~IDL)
      interface Control {};

      porttype ControlPorts {
        provides Control endpoint;
      };

      component Worker {
        port ControlPorts group;
      };

      connector Link {
        mirrorport ControlPorts group;
      };
    IDL

    [['Worker', false], ['Link', true]].each do |owner, mirror|
      port = root.resolve(owner).ports.first
      found = []
      port.annotations.each_for_id(IDL::AST::Port::EXTPORTDEF_ANNOTATION) { |ann| found << ann }
      assert_equal 1, found.size, owner
      assert_equal 'group', found.first[:extended_port_name].to_s, owner
      assert_equal 'endpoint', found.first[:base_name].to_s, owner
      assert_equal mirror, found.first[:mirror], owner
    end
  end
end
