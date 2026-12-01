require 'minitest/autorun'
require 'open3'
require 'rbconfig'
require 'tmpdir'

# Runs ridlc without a backend (null backend) in a subprocess, so no backend
# scanner mixin is loaded.
class NullBackendTest < Minitest::Test
  LIB = File.expand_path('../lib', __dir__)

  def ridlc(*args, chdir:)
    Open3.capture3(RbConfig.ruby, '-I', LIB, '-e', "require 'ridl/ridl'; IDL.run", '--', *args, chdir: chdir)
  end

  def test_parses_without_backend
    Dir.mktmpdir do |dir|
      File.write(File.join(dir, 'x.idl'), "module M { interface I { void f(in long a); }; };\n")
      _out, err, status = ridlc('x.idl', chdir: dir)
      assert status.success?, err
      refute_match(/chk_identifier/, err)
    end
  end

  def test_preprocess_without_backend
    Dir.mktmpdir do |dir|
      File.write(File.join(dir, 'x.idl'), "module M { interface I {}; };\n")
      _out, err, status = ridlc('--preprocess', '--output=x.pidlc', 'x.idl', chdir: dir)
      assert status.success?, err
      root, _includes = Marshal.load(File.binread(File.join(dir, 'x.pidlc')))
      assert root.resolve('M').resolve('I')
    end
  end

  def test_backend_identifier_check_takes_precedence
    script = <<~RUBY
      require 'ridl/runner'
      require 'ridl/require'
      module PrefixMixin
        def chk_identifier(ident)
          "_x_" + ident
        end
      end
      IDL::Scanner.include(PrefixMixin)
      parser = IDL::Parser.new(idlversion: 3, ignore_pidl: true)
      parser.parse('interface I {};')
      puts parser.instance_variable_get(:@d).root.resolve('I').lm_name
    RUBY
    out, err, status = Open3.capture3(RbConfig.ruby, '-I', LIB, '-e', script)
    assert status.success?, err
    assert_equal '_x_I', out.strip
  end
end
