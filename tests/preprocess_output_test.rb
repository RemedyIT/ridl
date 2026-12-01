require 'minitest/autorun'
require 'open3'
require 'rbconfig'
require 'tmpdir'

class PreprocessOutputTest < Minitest::Test
  ROOT = File.expand_path('..', __dir__)

  def preprocess(dir, input, output)
    Open3.capture3({ 'RIDL_BE_SELECT' => 'test' }, RbConfig.ruby, '-I', File.join(ROOT, 'lib'), '-I', ROOT,
                   '-e', "require 'ridl/ridl'; IDL.run", '--', '--preprocess', "--output=#{output}", input,
                   chdir: dir)
  end

  def test_writes_output_on_success
    Dir.mktmpdir do |dir|
      File.write(File.join(dir, 'ok.idl'), "module M { interface I {}; };\n")
      _out, err, status = preprocess(dir, 'ok.idl', 'ok.pidlc')
      assert status.success?, err

      require 'ridl/runner'
      require 'ridl/require'
      root, _includes = Marshal.load(File.binread(File.join(dir, 'ok.pidlc')))
      assert root.resolve('M').resolve('I')
    end
  end

  def test_no_output_file_on_failure
    Dir.mktmpdir do |dir|
      File.write(File.join(dir, 'bad.idl'), "interface I {\n")
      _out, _err, status = preprocess(dir, 'bad.idl', 'bad.pidlc')
      refute status.success?
      refute File.exist?(File.join(dir, 'bad.pidlc'))
    end
  end

  def test_existing_output_kept_on_failure
    Dir.mktmpdir do |dir|
      File.write(File.join(dir, 'bad.idl'), "interface I {\n")
      File.write(File.join(dir, 'bad.pidlc'), 'previous')
      _out, _err, status = preprocess(dir, 'bad.idl', 'bad.pidlc')
      refute status.success?
      assert_equal 'previous', File.read(File.join(dir, 'bad.pidlc'))
    end
  end
end
