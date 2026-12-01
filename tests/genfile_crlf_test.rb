require 'minitest/autorun'
require_relative 'genfile_regeneration_helper'

class GenFileCrlfTest < Minitest::Test
  include GenFileRegeneration

  def test_keeps_user_code_with_unix_line_endings
    assert_includes regenerate, 'user code'
  end

  def test_keeps_user_code_with_windows_line_endings
    content = regenerate(eol: :crlf)
    assert_includes content, 'user code'
    refute_includes content, "default\n"
  end

  def test_keeps_header_with_windows_line_endings
    Dir.mktmpdir do |dir|
      path = File.join(dir, 'x.cpp')
      IDL::GenFile.transaction do
        g = IDL::GenFile.new(path)
        g.write_regen_section('HEADER', header: true, default_content: 'default header')
        g.write_regen_section('user', default_content: 'default')
      end
      File.binwrite(path, File.read(path).sub('default header', 'my header').gsub("\n", "\r\n"))
      IDL::GenFile.transaction do
        g = IDL::GenFile.new(path, regenerate: true)
        g.write_regen_section('HEADER', header: true, default_content: 'default header')
        g.write_regen_section('user', default_content: 'default')
      end
      assert_includes File.binread(path), 'my header'
    end
  end
end
