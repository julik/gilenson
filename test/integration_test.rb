# frozen_string_literal: true

require "test_helper"
require "kramdown"
require "redcloth"

class IntegrationTest < Minitest::Test
  SOURCE = 'И вот "они *пошли* туда", и шли шли шли'

  def setup
    @gilenson = Gilenson.new(raw_output: false)
  end

  def test_kramdown
    html = Kramdown::Document.new(SOURCE, smart_quotes: "quot,quot,quot,quot").to_html
    assert_equal "<p>И&#160;вот &#171;они <em>пошли</em> туда&#187;, и&#160;шли шли&#160;шли</p>", @gilenson.process(html)
  end

  def test_redcloth
    html = RedCloth.new(SOURCE).to_html
    assert_equal "<p>И&#160;вот &#8220;они <strong>пошли</strong> туда&#8221;, и&#160;шли шли&#160;шли</p>", @gilenson.process(html)
  end
end
