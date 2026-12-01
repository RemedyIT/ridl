require 'minitest/autorun'
require 'ridl/runner'

class OptionDescriptionTest < Minitest::Test
  ParamSet = IDL::OptionList::Option::Group::ParamSet

  def test_description_is_stable
    set = ParamSet.new(description: ['set'], params: { 'a' => { description: ['param a'] } })
    assert_equal ['set', 'param a'], set.description
    assert_equal ['set', 'param a'], set.description
  end

  def test_help_text_is_stable
    optlist = IDL::OptionList.new
    optlist.for_switch '-X{export}', type: String, separator: true do |swcfg|
      swcfg.define_group :export, params: { 'st' => { option_name: :export_st, description: "-Xst\t\tExport stub code" } }
    end
    help = lambda do
      parser = OptionParser.new
      optlist.to_option_parser(parser, {})
      parser.to_s
    end
    first = help.call
    assert_equal 1, first.scan('Export stub code').size
    assert_equal first, help.call
  end
end
