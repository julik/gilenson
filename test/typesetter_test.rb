# frozen_string_literal: true

require "test_helper"

class TypesetterTest < Minitest::Test
  def test_arrows
    assert_equal "&#8592; <!-- <- -> --> &#8594;", "<- <!-- <- -> --> ->".gilensize
    assert_equal "раз&#160;&#8594; два", "раз -> два".gilensize
    assert_equal "x-&#62;y", "x->y".gilensize
    assert_equal "раз&#160;-&#62; два", "раз -> два".gilensize(arrows: false)
  end

  def test_number_ranges
    assert_equal '<span class="nobr">2004&#8211;2005</span>', "2004-2005".gilensize
    assert_equal '<span class="nobr">2004&#8211;12&#8211;30&#160;12:45:00</span>', "2004-12-30 12:45:00".gilensize
    assert_equal '<span class="nobr">(495)&#160;123&#8211;45&#8211;67</span>', "(495)123-45-67".gilensize
    assert_equal '<span class="nobr">Ту-154-200</span>', "Ту-154-200".gilensize
    assert_equal '<span class="nobr">COVID-19</span>', "COVID-19".gilensize
  end

  def test_urls_are_not_typeset
    assert_equal "http://example.com/2004-12-30/a-b", "http://example.com/2004-12-30/a-b".gilensize
    assert_equal "&#8220;http://example.com/&#8221;, вот", '"http://example.com/", вот'.gilensize
  end

  def test_inches
    assert_equal "&#8220;This one&#160;is&#160;12&#8243;&#8221;", '"This one is 12""'.gilensize
    assert_equal "17&#8243;", '17"'.gilensize
  end

  def test_balanced_and_stray_quotes
    assert_equal "&#171;раз &#171;два&#187;&#187;", '"раз "два""'.gilensize
    assert_equal 'x&#160;= ""', 'x = ""'.gilensize
    assert_equal 'слово"', 'слово"'.gilensize
  end

  def test_yo_is_a_letter
    assert_equal 'её&#160;ёж <span class="nobr">всё-таки</span>', "её ёж всё-таки".gilensize
  end

  def test_plus_minus
    assert_equal "a&#177;b", "a+-b".gilensize
    assert_equal "&#177;5", "+-5".gilensize
  end

  def test_units
    assert_equal "1500&#160;руб. за&#160;вход", "1500 руб. за вход".gilensize
  end

  def test_initials_need_two_separate_letters
    assert_equal "США. В&#160;Москве", "США. В Москве".gilensize
    assert_equal "США. В Москве", "США. В Москве".gilensize(wordglue: false)
  end

  def test_empty_parentheses_are_not_an_explanation
    assert_equal "NOW()", "NOW()".gilensize
  end

  def test_long_hostile_input_does_not_blow_up
    ['"', "(", "ABC(", '12"', "1-", " .", "П."].each do |piece|
      source = piece * 20_000
      started = Process.clock_gettime(Process::CLOCK_MONOTONIC)
      source.gilensize
      assert_operator Process.clock_gettime(Process::CLOCK_MONOTONIC) - started, :<, 5, piece
    end
  end
end
