require 'minitest/autorun'
require 'ridl/runner'

class OptionDescriptionNewlineTest < Minitest::Test
  def test_param_set_description_lines
    set = IDL::OptionList::Option::Group::ParamSet.new(description: "line1\nline2")
    assert_equal %w[line1 line2], set.description
  end

  def test_param_description_lines
    set = IDL::OptionList::Option::Group::ParamSet.new(params: { 'a' => { description: "first\nsecond" } })
    assert_equal %w[first second], set.description
  end

  def test_switch_description_lines
    optlist = IDL::OptionList.new
    optlist.for_switch '--example', description: "Line one.\nLine two."
    parser = OptionParser.new
    optlist.to_option_parser(parser, {})
    help = parser.to_s
    assert_match(/^\s+--example\s+Line one\.$/, help)
    assert_match(/^\s+Line two\.$/, help)
  end

  def test_literal_backslash_n_is_kept
    set = IDL::OptionList::Option::Group::ParamSet.new(description: 'C:\new')
    assert_equal ['C:\new'], set.description
  end
end
