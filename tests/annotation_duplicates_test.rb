require 'minitest/autorun'
require 'ridl/runner'
require 'ridl/require'
require_relative '../ridlbe/test/config'

class AnnotationDuplicatesTest < Minitest::Test
  def parse_idl(idl)
    parser = IDL::Parser.new(idlversion: 4, ignore_pidl: true)
    parser.parse(idl)
    parser.instance_variable_get(:@d).root
  end

  def ids(node)
    list = []
    node.annotations.each { |ann| list << ann.id }
    list
  end

  def test_each_annotation_is_stored_once
    root = parse_idl(<<~IDL)
      @ann @bit_bound(8) enum E { @first e1, e2 };
      @ann @bit_bound(8) bitmask B { @bv @position(3) b1, b2 };
      @ann struct S { long a; };
    IDL

    assert_equal %i[ann bit_bound], ids(root.resolve('E'))
    assert_equal [:first], ids(root.resolve('E').enumerators.first)
    assert_equal %i[ann bit_bound], ids(root.resolve('B'))
    assert_equal %i[bv position], ids(root.resolve('B').bitvalues.first)
    assert_equal [:ann], ids(root.resolve('S'))
  end

  def test_annotations_still_take_effect
    root = parse_idl(<<~IDL)
      @bit_bound(8) enum E { e1 };
      @bit_bound(8) bitmask B { @position(3) b1, b2 };
    IDL

    assert_equal 8, root.resolve('E').bitbound_bits
    assert_equal 8, root.resolve('B').bitbound_bits
    assert_equal [3, 4], root.resolve('B').bitvalues.map(&:position)
  end

  def test_template_module_instance_keeps_annotations
    root = parse_idl(<<~IDL)
      module T<typename X> {
        @ann enum E { e1 };
        typedef X Y;
      };
      module T<long> TL;
    IDL

    assert_equal [:ann], ids(root.resolve('TL').resolve('E'))
  end
end
