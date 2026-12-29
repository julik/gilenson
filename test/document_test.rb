# frozen_string_literal: true

require "test_helper"

class DocumentTest < Minitest::Test
  def setup
    @gilenson = Gilenson.new(raw_output: false)
  end

  def test_data_attributes_are_left_alone # https://github.com/julik/gilenson/issues/8
    assert_equal '<p data-id="2">text</p>', @gilenson.process("<p data-id='2'>text</p>")
    assert_equal '<a data-type="json" href="https://goo.gl">json</a>',
      @gilenson.process("<a data-type='json' href='https://goo.gl'>json</a>")
  end

  def test_quotes_pair_up_across_inline_tags
    assert_equal "&#171;<b>слово</b> и&#160;дело&#187;", @gilenson.process('"<b>слово</b> и дело"')
    assert_equal '&#171;<a href="q">мир</a>&#187;.', @gilenson.process('"<a href="q">мир</a>".')
    assert_equal "слово <b>&#8220;x&#8221;</b>", @gilenson.process('слово <b>"x"</b>')
  end

  def test_unclosed_quote_does_not_leak_into_the_next_block
    assert_equal "<p>&#171;раз</p><p>&#171;два&#187;</p>", @gilenson.process('<p>"раз</p><p>"два"</p>')
  end

  def test_blocks_are_glued_separately
    assert_equal "<p>сказал&#160;я</p><p>и&#160;ушел</p>", @gilenson.process("<p>сказал я</p><p>и ушел</p>")
  end

  def test_table_fragments_keep_their_tags
    assert_equal "<tr><td>раз</td></tr>", @gilenson.process("<tr><td>раз</td></tr>")
    assert_equal "<td>раз</td><td>два</td>", @gilenson.process("<td>раз</td><td>два</td>")
    assert_equal "<tbody><tr><th>раз</th></tr></tbody>", @gilenson.process("<tbody><tr><th>раз</th></tr></tbody>")
  end

  def test_whole_document
    assert_equal '<!DOCTYPE html><html><head><title>что-то &#8212; &#171;вот&#187;</title></head><body class="x">я&#160;и</body></html>',
      @gilenson.process('<!DOCTYPE html><html><head><title>что-то -- "вот"</title></head><body class="x">я и</body></html>')
  end

  def test_scripts_styles_and_comments_are_verbatim
    [
      '<script>if (a < b && c > d) { x = "&laquo; -- &#132;" }</script>',
      %(<script>//<![CDATA[\nvar a = "<b>&";//]]></script>),
      '<style>a > b { content: "&nbsp; -- " }</style>',
      '<!-- a -- b &amp; &laquo; "c" -->'
    ].each do |html|
      assert_equal html, @gilenson.process(html)
      assert_equal html, @gilenson.process(html, skip_code: false, copypaste: true)
    end
  end

  def test_textarea_and_svg_are_not_typeset
    assert_equal '<textarea>"a" -- &#60;b</textarea>', @gilenson.process('<textarea>"a" -- &lt;b</textarea>')
    assert_equal "<svg><text>a -- b</text></svg>", @gilenson.process("<svg><text>a -- b</text></svg>")
  end

  def test_no_markup_where_it_can_not_go
    assert_equal '<img alt="что-то &#174; БСЭ&#8201;(энциклопедия)">', @gilenson.process('<img alt="что-то (r) БСЭ(энциклопедия)">')
    assert_equal "<option>что-то</option>", @gilenson.process("<option>что-то</option>")
    assert_equal "<nobr>что-то</nobr>", @gilenson.process("<nobr>что-то</nobr>")
  end

  def test_unknown_entities_and_private_use_characters_survive
    assert_equal "&eacute; &#x41F; \u{F0001} \u{10FFFD}", @gilenson.process("&eacute; &#x41F; \u{F0001} \u{10FFFD}")
  end

  def test_raw_output_keeps_markup_escaped
    assert_equal "&#60;script&#62; &#38;\u00A0«я»", @gilenson.process("&lt;script&gt; &amp;&nbsp;&laquo;я&raquo;", raw_output: true)
  end

  def test_second_pass_changes_nothing
    source = '<p>И вот "они <b>пошли</b>" -- (c) 2004-2005, что-то. ЖЗЛ(Жизнь "людей") (495) 123-45-67 П. И. Петров...</p>'
    once = @gilenson.process(source)
    assert_equal once, @gilenson.process(once)
  end

  def test_empty_input
    assert_equal "", @gilenson.process("")
    assert_equal "", @gilenson.process("  ")
    assert_equal "", Gilenson.new.process(nil)
  end

  def test_input_is_not_modified
    source = +'"раз" -- два'
    @gilenson.process(source)
    assert_equal '"раз" -- два', source
  end
end
