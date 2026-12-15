require 'minitest/autorun'
require 'ridl/runner'
require 'ridl/require'
require_relative '../ridlbe/test/config'

class OnewayOperationTest < Minitest::Test
  def parse_idl(idl)
    parser = IDL::Parser.new(idlversion: 3, ignore_pidl: true)
    parser.parse(idl)
    parser.instance_variable_get(:@d).root
  end

  def test_accepts_valid_oneway_operations
    root = parse_idl(<<~IDL)
      interface I {
        oneway void ping();
        oneway void send(in string text, in long count);
        oneway void tagged(in string tag) context ("user");
      };
      module T<typename X> {
        interface J {
          oneway void push(in X value);
        };
      };
      module T<long> TL;
    IDL

    ops = root.resolve('I').operations
    assert ops.all?(&:oneway)
    assert root.resolve('TL').resolve('J').operations.first.oneway
  end

  def test_rejects_oneway_with_non_void_result
    error = assert_raises(IDL::ParseError) { parse_idl('interface I { oneway long f(); };') }
    assert_match(/oneway operation I::f must return void/, error.message)
  end

  def test_rejects_oneway_with_out_or_inout_parameter
    %w[out inout].each do |direction|
      error = assert_raises(IDL::ParseError, direction) do
        parse_idl("interface I { oneway void f(in long a, #{direction} long b); };")
      end
      assert_match(/oneway operation I::f can only have 'in' parameters: b/, error.message)
    end
  end

  def test_rejects_oneway_with_raises
    error = assert_raises(IDL::ParseError) do
      parse_idl('exception X {}; interface I { oneway void f() raises (X); };')
    end
    assert_match(/oneway operation I::f cannot raise user exceptions/, error.message)
  end

  def test_two_way_operations_are_unchanged
    root = parse_idl(<<~IDL)
      exception X {};
      interface I {
        long f(in long a, out long b, inout long c) raises (X);
      };
    IDL

    refute root.resolve('I').operations.first.oneway
  end
end
