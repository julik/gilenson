# frozen_string_literal: true

require "test_helper"

class ConfigTest < Minitest::Test
  def setup
    @gilenson = Gilenson.new(raw_output: false)
  end

  def test_settings_have_accessors
    @gilenson.dash = false
    refute @gilenson.dash
    assert @gilenson.emdash
    assert_raises(NoMethodError) { @gilenson.bararara }
  end

  def test_all_touches_filters_only
    @gilenson.configure!(all: false)
    assert_equal '<b title="a -- b">что-то -- "вот"</b>', @gilenson.process('<b title="a -- b">что-то -- "вот"</b>')

    @gilenson.configure!(all: true)
    refute @gilenson.enforce_ru_quotes
    refute @gilenson.skip_attr
  end

  def test_all_can_be_combined_with_other_settings
    assert_equal "что-то &#8212; вот", @gilenson.process("что-то -- вот", all: false, emdash: true)
  end

  def test_options_of_a_call_are_not_retained
    @gilenson.process("раз", dash: false, raw_output: true)
    assert @gilenson.dash
    refute @gilenson.raw_output
  end

  def test_apply_runs_a_single_filter
    assert_equal "Вот&#160;так (c) дальше", @gilenson.apply(:wordglue, "Вот так (c) дальше")
    assert_equal "<b>Вот</b> &#8212; так", @gilenson.apply(:emdash, "<b>Вот</b> -- так")
    assert_raises(Gilenson::UnknownSetting) { @gilenson.apply(:html, "Вот") }
  end

  def test_glyphs_belong_to_the_instance
    @gilenson.glyph[:nbsp] = "&nbsp;"
    assert_equal "Вот\u00A0так", Gilenson.new.process("Вот так")
  end

  def test_text_given_to_the_constructor
    assert_equal "Вот\u00A0так", Gilenson.new("Вот так").to_html
    assert_equal "Вот так", Gilenson.new("Вот так", wordglue: false).to_html
  end
end
