require 'minitest/autorun'
require 'ridl/runner'
require 'ridl/require'
require 'tmpdir'
require_relative '../ridlbe/test/config'

class IncludeIdentityTest < Minitest::Test
  def parse_file(path)
    parser = IDL::Parser.new(idlversion: 3, ignore_pidl: true)
    File.open(path) { |io| parser.parse(io) }
    parser.instance_variable_get(:@d).root
  end

  def write(dir, name, content)
    path = File.join(dir, name)
    FileUtils.mkdir_p(File.dirname(path))
    File.write(path, content)
    path
  end

  def test_different_files_with_the_same_name_are_both_included
    Dir.mktmpdir do |dir|
      write(dir, 'a/common.idl', "module A { typedef long T; };\n")
      write(dir, 'b/common.idl', "module B { typedef short T; };\n")
      write(dir, 'a/use_a.idl', "#include \"common.idl\"\n")
      write(dir, 'b/use_b.idl', "#include \"common.idl\"\n")
      main = write(dir, 'main.idl', "#include \"a/use_a.idl\"\n#include \"b/use_b.idl\"\ntypedef A::T AT;\ntypedef B::T BT;\n")
      root = Dir.chdir(dir) { parse_file(main) }

      assert_kind_of IDL::Type::Long, root.resolve('AT').idltype.resolved_type
      assert_kind_of IDL::Type::Short, root.resolve('BT').idltype.resolved_type
    end
  end

  def test_same_file_with_different_names_is_included_once
    Dir.mktmpdir do |dir|
      write(dir, 'shared.idl', "module S { typedef long T; };\n")
      main = write(dir, 'main.idl', "#include \"shared.idl\"\n#include \"./shared.idl\"\n#include \"sub/../shared.idl\"\ntypedef S::T ST;\n")
      FileUtils.mkdir_p(File.join(dir, 'sub'))
      root = Dir.chdir(dir) { parse_file(main) }

      assert_kind_of IDL::Type::Long, root.resolve('ST').idltype.resolved_type
    end
  end

  def test_same_file_with_the_same_name_is_included_once
    Dir.mktmpdir do |dir|
      write(dir, 'shared.idl', "module S { typedef long T; };\n")
      main = write(dir, 'main.idl', "#include \"shared.idl\"\n#include \"shared.idl\"\n")
      root = Dir.chdir(dir) { parse_file(main) }
      assert root.resolve('S').resolve('T')
    end
  end

  def test_include_recorded_by_name_without_existing_file
    # e.g. includes recorded in a preprocessed .pidlc built elsewhere
    delegator = IDL::Delegator.new({})
    recorded = Struct.new(:fullpath, :preprocessed) do
      def is_preprocessed?
        preprocessed
      end
    end
    delegator.instance_variable_get(:@includes)['orb.idl'] = recorded.new('/no/such/dir/orb.idl', true)

    assert delegator.is_included?('orb.idl')
    assert delegator.is_included?('orb.idl', '/other/place/orb.idl')
    refute delegator.is_included?('other.idl', '/other/place/other.idl')
  end
end
