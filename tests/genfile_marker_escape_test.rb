require 'minitest/autorun'
require_relative 'genfile_regeneration_helper'

class GenFileMarkerEscapeTest < Minitest::Test
  include GenFileRegeneration

  def test_default_marker
    assert_includes regenerate, 'user code'
  end

  def test_markers_with_regexp_characters
    ['MARK+(x)', 'a.b*c', '[gen]', '$REGEN^', 'x|y'].each do |marker|
      assert_includes regenerate({ regen_marker: marker }), 'user code', marker
    end
  end

  def test_marker_is_not_a_pattern
    # 'a.c' must not match another marker like 'abc'
    Dir.mktmpdir do |dir|
      path = File.join(dir, 'x.cpp')
      IDL::GenFile.transaction do
        IDL::GenFile.new(path, regen_keep_header: false, regen_marker: 'abc').write_regen_section('user', default_content: 'other')
      end
      IDL::GenFile.transaction do
        IDL::GenFile.new(path, regen_keep_header: false, regen_marker: 'a.c', regenerate: true).write_regen_section('user', default_content: 'default')
      end
      refute_includes File.read(path), 'other'
    end
  end
end
