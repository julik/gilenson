# frozen_string_literal: true

require "test_helper"

class TypesetterTest < Minitest::Test
  def setup
    @gilenson = Gilenson.new(raw_output: false)
  end

  def test_arrows
    assert_equal "&#8592; <!-- <- -> --> &#8594;", @gilenson.process("<- <!-- <- -> --> ->")
    assert_equal "раз&#160;&#8594; два", @gilenson.process("раз -> два")
    assert_equal "x-&#62;y", @gilenson.process("x->y")
    assert_equal "раз&#160;-&#62; два", @gilenson.process("раз -> два", arrows: false)
  end

  def test_number_ranges
    assert_equal '<span class="nobr">2004&#8211;2005</span>', @gilenson.process("2004-2005")
    assert_equal '<span class="nobr">2004&#8211;12&#8211;30&#160;12:45:00</span>', @gilenson.process("2004-12-30 12:45:00")
    assert_equal '<span class="nobr">(495)&#160;123&#8211;45&#8211;67</span>', @gilenson.process("(495)123-45-67")
    assert_equal '<span class="nobr">Ту-154-200</span>', @gilenson.process("Ту-154-200")
    assert_equal '<span class="nobr">COVID-19</span>', @gilenson.process("COVID-19")
  end

  def test_urls_are_not_typeset
    assert_equal "http://example.com/2004-12-30/a-b", @gilenson.process("http://example.com/2004-12-30/a-b")
    assert_equal "&#8220;http://example.com/&#8221;, вот", @gilenson.process('"http://example.com/", вот')
  end

  def test_inches
    assert_equal "&#8220;This one&#160;is&#160;12&#8243;&#8221;", @gilenson.process('"This one is 12""')
    assert_equal "17&#8243;", @gilenson.process('17"')
  end

  def test_balanced_and_stray_quotes
    assert_equal "&#171;раз &#171;два&#187;&#187;", @gilenson.process('"раз "два""')
    assert_equal 'x&#160;= ""', @gilenson.process('x = ""')
    assert_equal 'слово"', @gilenson.process('слово"')
  end

  def test_yo_is_a_letter
    assert_equal 'её&#160;ёж <span class="nobr">всё-таки</span>', @gilenson.process("её ёж всё-таки")
  end

  def test_plus_minus
    assert_equal "a&#177;b", @gilenson.process("a+-b")
    assert_equal "&#177;5", @gilenson.process("+-5")
  end

  def test_units
    assert_equal "1500&#160;руб. за&#160;вход", @gilenson.process("1500 руб. за вход")
  end

  def test_initials_need_two_separate_letters
    assert_equal "США. В&#160;Москве", @gilenson.process("США. В Москве")
    assert_equal "США. В Москве", @gilenson.process("США. В Москве", wordglue: false)
  end

  def test_empty_parentheses_are_not_an_explanation
    assert_equal "NOW()", @gilenson.process("NOW()")
  end

  def test_long_hostile_input_does_not_blow_up
    ['"', "(", "ABC(", '12"', "1-", " .", "П."].each do |piece|
      source = piece * 20_000
      started = Process.clock_gettime(Process::CLOCK_MONOTONIC)
      @gilenson.process(source)
      assert_operator Process.clock_gettime(Process::CLOCK_MONOTONIC) - started, :<, 5, piece
    end
  end
end
