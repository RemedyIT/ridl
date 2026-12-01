require 'minitest/autorun'
require 'ridl/runner'
require 'ridl/require'
require_relative '../ridlbe/test/config'

class TemplateModuleParameterTest < Minitest::Test
  def test_instantiates_template_module_with_type_parameters
    parser = IDL::Parser.new(idlversion: 3, ignore_pidl: true)
    parser.parse(<<~IDL)
      module Holder<typename T, struct S, enum E, interface I, const long N> {
        typedef T Value;
        typedef S Record;
        typedef E Kind;
        typedef I Target;
        const long Size = N;
      };

      struct Point { long x; };
      enum Color { red, green };
      interface Control {};

      module Holder<long, Point, Color, Control, 3> Instance;
    IDL

    instance = parser.instance_variable_get(:@d).root.resolve('Instance')
    assert_equal 'Point', instance.resolve('Record').idltype.resolved_type.node.name
    assert_equal 'Color', instance.resolve('Kind').idltype.resolved_type.node.name
    assert_equal 'Control', instance.resolve('Target').idltype.resolved_type.node.name
    assert_equal 3, instance.resolve('Size').value
  end
end
