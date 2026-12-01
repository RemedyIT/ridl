require 'minitest/autorun'
require_relative 'genfile_regeneration_helper'

class GenFileMarkerPostfixTest < Minitest::Test
  include GenFileRegeneration

  def test_keeps_user_code_with_marker_postfix
    content = regenerate({ regen_marker_prefix: '/*', regen_marker_postfix: ' */' })
    assert_includes content, 'user code'
    assert_includes content, '- BEGIN : user */'
  end

  def test_keeps_user_code_with_html_style_markers
    assert_includes regenerate({ regen_marker_prefix: '<!--', regen_marker_postfix: ' -->' }), 'user code'
  end

  def test_section_id_with_spaces_and_postfix
    assert_includes regenerate({ regen_marker_prefix: '/*', regen_marker_postfix: ' */' }, sectionid: 'my section'), 'user code'
  end

  def test_keeps_user_code_without_postfix
    assert_includes regenerate, 'user code'
  end
end
