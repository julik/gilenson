# frozen_string_literal: true

require "test_helper"

class GilensonTest < Minitest::Test
  def setup
    @gilenson = Gilenson.new
  end

  def test_tag_lift
    assert_equal 'Вот&#160;такие<tag some="foo&#62;">  <tagmore></tagmore> дела</tag>', @gilenson.process("Вот такие<tag some='foo>' />  <tagmore></tagmore> дела")
  end

  def test_whole_paragraph
    assert_equal "<p>Теперь добираться до&#160;офиса стало удобнее. " \
      'Для&#160;этого мы&#160;разместили в&#160;разделе <a href="#">«Контакт»</a> окно вебкамеры. <br>' \
      "Удачной дороги! </p>",
      @gilenson.process("<p>Теперь добираться до офиса стало удобнее. " \
      'Для этого мы разместили в разделе <a href="#">«Контакт»</a> окно вебкамеры. <br>' \
      "Удачной дороги! </p>")
  end

  def test_phones
    assert_equal '<span class="nobr">3&#8211;12&#8211;30</span>', @gilenson.process("3-12-30")
    assert_equal '<span class="nobr">12&#8211;34&#8211;56</span>', @gilenson.process("12-34-56")
    assert_equal '<span class="nobr">88&#8211;25&#8211;04</span>', @gilenson.process("88-25-04")
    assert_equal '+7 <span class="nobr">(99284)&#160;65&#8211;818</span>', @gilenson.process("+7 (99284) 65-818")
    assert_equal '<span class="nobr">725&#8211;01&#8211;10</span>', @gilenson.process("725-01-10")
  end

  def test_acronyms_with_html_output
    assert_equal '<abbr title="Большая советская энциклопедия">БСЭ</abbr>', @gilenson.process("БСЭ(Большая советская энциклопедия)")
    assert_equal '<abbr title="Advanced Micro Devices">AMD</abbr>',
      @gilenson.process("AMD(Advanced Micro Devices)")
    assert_equal '<abbr title="Расширяемый язык разметки">XML</abbr>',
      @gilenson.process("XML(Расширяемый язык разметки)")
  end

  def test_acronyms_should_escape_entities
    @gilenson.configure(raw_output: false)
    assert_equal '<abbr title="Знак &#60;">БВГ</abbr>', @gilenson.process("БВГ(Знак <)")
  end

  def test_acronyms_with_text_output
    @gilenson.configure(raw_output: true)
    thin_space = [8201].pack("U")
    assert_equal "так утверждает БСЭ#{thin_space}(Большая советская энциклопедия)",
      @gilenson.process("так утверждает БСЭ(Большая советская энциклопедия)")
  end

  def test_address
    assert_equal "табл.&#160;2, рис.&#160;2.10", @gilenson.process("табл. 2, рис. 2.10")
    assert_equal "офис&#160;415, оф.340, д.5, ул.&#160;Народной Воли, пл. Малышева", @gilenson.process("офис 415, оф.340, д.5, ул. Народной Воли, пл. Малышева")
  end

  def test_html_entities_replace
    assert_equal "&#34; &#38; &#39; &#62; &#60; &#160; &#167; &#169; &#171; &#174; &#176; &#177; &#183; &#187; &#8211; &#8212; &#8216; &#8217; &#8220; &#8221; &#8222; &#8226; &#8230; &#8482; &#8722;", @gilenson.process("&quot; &amp; &apos; &gt; &lt; &nbsp; &sect; &copy; &laquo; &reg; &deg; &plusmn; &middot; &raquo; &ndash; &mdash; &lsquo; &rsquo; &ldquo; &rdquo; &bdquo; &bull; &hellip; &trade; &minus;")
  end

  def test_non_displayable_entities_replace1 # not_correct_number
    assert_equal "&#8222; &#8230; &#39; &#8220; &#8221; &#8226; &#8211; &#8212; &#8482;", @gilenson.process("&#132; &#133; &#146; &#147; &#148; &#149; &#150; &#151; &#153;")
  end

  def test_non_displayable_entities_replace2 # copy&paste
    @gilenson.configure!(copypaste: true)
    assert_equal "&#171; &#160; &#187; &#167; &#169; &#174; &#176; &#177; &#182; &#183; &#8211; &#8212; &#8216; &#8217; &#8220; &#8221; &#8222; &#8226; &#8230; &#8470; &#8482; &#8722; &#8201; &#8243;", @gilenson.process("«   » § © ® ° ± ¶ · – — ‘ ’ “ ” „ • … № ™ −   ″")
  end

  def test_nbsp_removed_on_anchor_start
    assert_equal "abcd", @gilenson.process(" abcd")
  end

  def test_nbsp_removed_on_anchor_end
    assert_equal "abcd", @gilenson.process("abcd ")
  end

  def test_specials
    assert_equal "&#169;Кукуц", @gilenson.process("(c)Кукуц")
    assert_equal "&#169; 2002, &#169; 2003, &#169; 2004, &#169; 2005 &#8212; тоже без&#160;пробелов: &#169;2002, &#169;Кукуц. однако: варианты (а) и&#160;(с)", @gilenson.process("(с) 2002, (С) 2003, (c) 2004, (C) 2005 -- тоже без пробелов: (с)2002, (c)Кукуц. однако: варианты (а) и (с)")
    assert_equal "+5&#176;С, +17&#176;C, &#8211;275&#176;F", @gilenson.process("+5^С, +17^C, -275^F")
    assert_equal "об&#160;этом подробнее &#8212; читай &#167;25", @gilenson.process("об этом подробнее -- читай (p)25")
    assert_equal "один же&#160;минус &#8211; краткое тире", @gilenson.process("один же минус - краткое тире")
    assert_equal "Sharpdesign&#8482;, Microsoft<sup>&#174;</sup>", @gilenson.process("Sharpdesign(tm), Microsoft(r)")
  end

  def test_breaking
    assert_equal "скажи, мне, ведь не&#160;даром! Москва, клеймённая пожаром. Французу отдана", @gilenson.process("скажи ,мне, ведь не даром !Москва, клеймённая пожаром .Французу отдана")
    assert_equal "so&#160;be it, my&#160;liege. Tiny dwellers roam thru midnight! Hell raised, the&#160;Balrog is&#160;hiding in&#160;your backyard!", @gilenson.process("so be it ,my liege .Tiny dwellers roam thru midnight !Hell raised, the Balrog is hiding in your backyard!")
    assert_equal 'при&#160;установке командой строки в&#160;?page=help <span class="nobr">бла-бла-бла-бла</span>', @gilenson.process("при установке командой строки в ?page=help бла-бла-бла-бла")
    assert_equal 'как&#160;интересно будет переноситься со&#160;строки на&#160;строку <span class="nobr">что-то</span> разделённое дефисом, ведь дефис тот&#160;тоже ведь из&#160;наших. <span class="nobr">Какие-то</span> браузеры думают, что&#160;следует переносить и&#160;его&#8230;', @gilenson.process("как интересно будет переноситься со строки на строку что-то разделённое дефисом, ведь дефис тот тоже ведь из наших. Какие-то браузеры думают, что следует переносить и его...")
  end

  def test_forced_quotes
    assert_equal "кавычки &#171;расставлены&#187; &#8220;in a&#160;chaotic order&#8221;",
      @gilenson.process('кавычки "расставлены" "in a chaotic order"')
    assert_equal "кавычки &#8220;расставлены&#8221; &#8220;in a&#160;chaotic order&#8221;",
      @gilenson.process('кавычки "расставлены" "in a chaotic order"', enforce_en_quotes: true)
    assert_equal "кавычки &#171;расставлены&#187; &#171;in a&#160;chaotic order&#187;",
      @gilenson.process('кавычки "расставлены" "in a chaotic order"', enforce_ru_quotes: true)
  end

  def test_quotes
    assert_equal "english &#8220;quotes&#8221; should be&#160;quite like this", @gilenson.process('english "quotes" should be quite like this')
    assert_equal "русские же&#160;&#171;оформляются&#187; подобным образом", @gilenson.process('русские же "оформляются" подобным образом')
    assert_equal "кавычки &#171;расставлены&#187; &#8220;in a&#160;chaotic order&#8221;", @gilenson.process('кавычки "расставлены" "in a chaotic order"')
    assert_equal "диагональ моего монитора &#8212; 17&#8243;, а&#160;размер пениса &#8212; 1,5&#8243;", @gilenson.process('диагональ моего монитора -- 17", а размер пениса -- 1,5"')
    assert_equal "в&#160;толщину, &#171;вложенные &#8220;quotes&#8221; вот&#160;так&#187;, &#8220;or it&#160;&#171;будет вложено&#187; elsewhere&#8221;", @gilenson.process('в толщину, "вложенные "quotes" вот так", "or it "будет вложено" elsewhere"')
    assert_equal "&#8220;complicated &#171;кавычки&#187;, &#171;странные &#8220;includements&#8221; кавычек&#187;", @gilenson.process('"complicated "кавычки", "странные "includements" кавычек"')
    assert_equal "&#8220;double &#8220;quotes&#8221;", @gilenson.process('"double "quotes"')
    assert_equal "&#171;дважды вложенные &#171;кавычки&#187;", @gilenson.process('"дважды вложенные "кавычки"')
    assert_equal "&#171;01/02/03&#187;, дискеты в&#160;5.25&#8243;", @gilenson.process('"01/02/03", дискеты в 5.25"')
    assert_equal "после троеточия правая кавычка &#8212; &#171;Вот&#8230;&#187;", @gilenson.process('после троеточия правая кавычка -- "Вот..."')
    assert_equal "setlocale(LC_ALL, &#8220;ru_RU.UTF8&#8221;);", @gilenson.process('setlocale(LC_ALL, "ru_RU.UTF8");')
    assert_equal "&#8220;read, write, delete&#8221; с&#160;флагом &#8220;only_mine&#8221;", @gilenson.process('"read, write, delete" с флагом "only_mine"')
    assert_equal "&#171;Двоеточие:&#187;, &#171;такую умную тему должен писать чувак умеющий скрипты скриптить.&#187;", @gilenson.process('"Двоеточие:", "такую умную тему должен писать чувак умеющий скрипты скриптить."')
    assert_equal "(&#171;Вики != HTML&#187; &#8212; &#171;Вики != HTML&#187; &#8212; (&#171;всякая чушь&#187;))", @gilenson.process('("Вики != HTML" -- "Вики != HTML" -- ("всякая чушь"))')
    assert_equal "&#171;фигня123&#187;, &#8220;fignya123&#8221;", @gilenson.process('"фигня123", "fignya123"')
    assert_equal '&#171;несбалансированные &#171;кавычки&#187;&#187;" (три в&#160;конце) &#8212; связано с&#160;синтаксисом ваки', @gilenson.process('"несбалансированные "кавычки""" (три в конце) -- связано с синтаксисом ваки')
    assert_equal "&#171;разноязыкие quotes&#187;", @gilenson.process('"разноязыкие quotes"')
    assert_equal "&#171;multilanguage кавычки&#187;", @gilenson.process('"multilanguage кавычки"')
  end

  def test_additional_quote_cases
    assert_equal "&#171;И это&#160;называется языком?&#187;, &#8212; таков был&#160;его вопрос",
      @gilenson.process(' "И это называется языком?", -- таков был его вопрос ')

    assert_equal "&#171;Он &#8212; сволочь!&#187;, сказал&#160;я",
      @gilenson.process(' "Он -- сволочь!", сказал я ')
  end

  def test_initials
    assert_equal "Это&#160;нам сказал П.И.&#8201;Петров", @gilenson.process("Это нам сказал П. И. Петров")

    assert_equal "А&#160;Ефимов&#8230;",
      @gilenson.process("А Ефимов...")

    assert_equal "Обратился за&#160;ПО. К&#160;негодяям.",
      @gilenson.process("Обратился за ПО. К негодяям.")

    assert_equal "ГО&#160;Самарской обл.",
      @gilenson.process("ГО Самарской обл.")

    assert_equal "ГОР&#160;Самарской обл.",
      @gilenson.process("ГОР Самарской обл.")

    assert_equal "КОШМАР Самарской обл.",
      @gilenson.process("КОШМАР Самарской обл.")

    assert_equal "УФПС Самарской обл.",
      @gilenson.process("УФПС Самарской обл.")
  end

  def test_nbsp_last_letters
    assert_equal "сказал&#160;я", @gilenson.process("сказал я")
    assert_equal "сказал&#160;я!", @gilenson.process("сказал я!")
    assert_equal "сказал&#160;я?", @gilenson.process("сказал я?")
    assert_equal "сказал&#160;я&#8230;", @gilenson.process("сказал я...")
    assert_equal "сказал&#160;он&#8230;", @gilenson.process("сказал он...")
    assert_equal "сказали&#160;мы?..", @gilenson.process("сказали мы?..")
    assert_equal "сказали&#160;мы?!", @gilenson.process("сказали мы?!")
    assert_equal "сказали мы?!!!", @gilenson.process("сказали мы?!!!")
    assert_equal "сказали нам", @gilenson.process("сказали нам")
    assert_equal "(сказали&#160;им)", @gilenson.process("(сказали им)")
    assert_equal "Справка&#160;09", @gilenson.process("Справка 09")
  end

  def test_wordglue_combined_with_glyphs # http://pixel-apes.com/typografica/trako/12
    assert_equal "&#171;Справка&#160;09&#187;", @gilenson.process('"Справка 09"', wordglue: true)
  end

  def test_marker_bypass
    assert_equal "<p><span class=\"nobr\">МИЭЛЬ-Недвижимость</span></p>",
      @gilenson.process("<p>МИЭЛЬ-Недвижимость</p>"),
      "Секция nobr должна быть проставлена"
    assert_equal "<p><span class=\"nobr\">МИЭЛЬ-Недвижимость</span></p>",
      @gilenson.process("<p><span class=\"nobr\">МИЭЛЬ-Недвижимость</span></p>"),
      "Секция nobr должна быть проставлена единожды"
  end

  def test_skip_code
    @gilenson.configure!(all: true, skip_code: true)

    assert_equal "<code>Скип -- скип!</code>",
      @gilenson.process("<code>Скип -- скип!</code>")

    assert_equal '<code attr="test -- attr">Скип -- скип!</code>',
      @gilenson.process('<code attr="test -- attr">Скип -- скип!</code>')

    assert_equal "<tt>Скип -- скип!</tt> test &#8212; test <tt attr=\"test -- attr\">Скип -- скип!</tt>",
      @gilenson.process("<tt>Скип -- скип!</tt> test -- test <tt attr='test -- attr'>Скип -- скип!</tt>")

    assert_equal "<tt>Скип -- скип!</tt><tt>Скип -- скип!</tt> &#8212; <code attr=\"test -- attr\">Скип -- скип!</code>",
      @gilenson.process("<tt>Скип -- скип!</tt><tt>Скип -- скип!</tt> -- <code attr='test -- attr'>Скип -- скип!</code>")

    assert_equal "<ttt>Скип &#8212; скип!</ttt>",
      @gilenson.process("<ttt>Скип -- скип!</tt>")

    assert_equal "<tt>Скип -- скип!</tt>",
      @gilenson.process("<tt>Скип -- скип!</ttt>")

    assert_equal "Ах, &#8212; <code>var x = j // -- тест</code>",
      @gilenson.process("Ах, -- <code>var x = j // -- тест</code>")

    assert_equal "<![CDATA[ CDATA -- ]]> &#8212; CDATA",
      @gilenson.process("<![CDATA[ CDATA -- ]]> -- CDATA")

    assert_equal "<![CDATA[ CDATA -- >] -- CDATA ]]> &#8212; <![CDATA[ CDATA ]> -- CDATA ]]>",
      @gilenson.process("<![CDATA[ CDATA -- >] -- CDATA ]]> -- <![CDATA[ CDATA ]> -- CDATA ]]>")

    assert_equal "<![CDATA[ CDATA -- >] -- CDATA ]]> &#8212; <![CDATA[ CDATA ]> -- CDATA ]]>  &#8212; CDATA ]]&#62;",
      @gilenson.process("<![CDATA[ CDATA -- >] -- CDATA ]]> -- <![CDATA[ CDATA ]> -- CDATA ]]>  -- CDATA ]]>")

    @gilenson.configure!(skip_code: false)

    assert_equal "Ах, &#8212; <code>var x&#160;= j&#160;// &#8212; тест</code>",
      @gilenson.process("Ах, -- <code>var x = j // -- тест</code>")
  end

  def test_skip_attr
    @gilenson.configure!(skip_attr: true)

    assert_equal "<a href=\"#\" attr=\"смотри -- смотри\" title=\"test -- me\" alt=\"смотри -- смотри\">just &#8212; test</a>",
      @gilenson.process("<a href='#' attr='смотри -- смотри' title='test -- me' alt=\"смотри -- смотри\">just -- test</a>")

    assert_equal 'мы&#160;напишем title="test &#8212; me" и&#160;alt=\'test &#8212; me\', вот',
      @gilenson.process('мы напишем title="test -- me" и alt=\'test -- me\', вот')

    @gilenson.configure!(skip_attr: false)

    assert_equal "<a href=\"#\" attr=\"смотри -- смотри\" title=\"test &#8212;&#160;me\" alt=\"смотри &#8212; смотри\">just &#8212; test</a>",
      @gilenson.process("<a href='#' attr='смотри -- смотри' title='test -- me' alt=\"смотри -- смотри\">just -- test</a>")

    assert_equal 'мы&#160;напишем title="test &#8212; me" и&#160;alt=\'test &#8212; me\', вот',
      @gilenson.process('мы напишем title="test -- me" и alt=\'test -- me\', вот')
  end

  def test_escape_html
    assert_equal "Используйте &#38; вместо &#38;amp;",
      @gilenson.process("Используйте &#38; вместо &#38;amp;")

    @gilenson.configure!(html: false)

    assert_equal "&#38;#38; &#8212; &#38;amp; &#60;code/&#62; &#60;some_tag&#62;таги не&#160;пройдут!&#60;/some_tag&#62;. Ну&#160;и?..",
      @gilenson.process("&#38; -- &amp; <code/> <some_tag>таги не пройдут!</some_tag>. Ну и?..")

    assert_equal "Используйте &#38;#38; вместо &#38;amp;",
      @gilenson.process("Используйте &#38; вместо &amp;")
  end

  def test_ampersand_in_urls
    @gilenson.configure!(html: false)

    assert_equal "&#60;a href='test?test5=5&#38;#38;test6=6'&#62;test&#38;#38;&#60;/a&#62;",
      @gilenson.process("<a href='test?test5=5&#38;test6=6'>test&#38;</a>")

    @gilenson.configure!(html: true)

    assert_equal '<a href="test?test7=7&#38;test8=8">test&#38;</a>',
      @gilenson.process("<a href='test?test7=7&#38;test8=8'>test&#38;</a>")

    assert_equal '<a href="test?test9=9&#038;test10=10">test&#038;</a>',
      @gilenson.process("<a href='test?test9=9&#038;test10=10'>test&#038;</a>")

    assert_equal '<a href="test?test11=11&#38;test12=12">test&#38;</a>',
      @gilenson.process("<a href='test?test11=11&test12=12'>test&</a>")

    assert_equal '<a href="test?test12=12&#38;">test</a>',
      @gilenson.process("<a href='test?test12=12&amp;'>test</a>")

    assert_equal '<a href="test?x=1&#38;y=2" title="&#38;-amp, &#8230;-hellip">test</a>',
      @gilenson.process("<a href='test?x=1&y=2' title='&#38;-amp, &#8230;-hellip'>test</a>")

    assert_equal '<a href="test?x=3&#039;y=4">test</a>',
      @gilenson.process("<a href='test?x=3&#039;y=4'>test</a>")

    @gilenson.glyph[:amp] = "&amp;"

    assert_equal '<a href="test?test11=11&amp;test12=12">test&amp;</a>',
      @gilenson.process("<a href='test?test11=11&test12=12'>test&</a>")

    assert_equal '<a href="test?test13=13&amp;test14=14">test&amp;</a>',
      @gilenson.process("<a href='test?test13=13&amp;test14=14'>test&</a>")

    assert_equal '<a href="test?test15=15&amppp;test16=16">test&amp;</a>',
      @gilenson.process("<a href='test?test15=15&amppp;test16=16'>test&</a>")
  end
end

class GilensonConfigurationTest < Minitest::Test
  def setup
    @gilenson = Gilenson.new
  end

  def test_settings_as_tail_arguments
    assert_equal "Ну&#160;и куда вот&#160;&#8212; да&#160;туда!",
      @gilenson.process("Ну и куда вот -- да туда!")

    assert_equal "Ну и куда вот &#8212; да туда!",
      @gilenson.process("Ну и куда вот -- да туда!", dash: false, dashglue: false, wordglue: false)

    assert_equal "Ну&#160;и куда вот&#160;&#8212; да&#160;туда!",
      @gilenson.process("Ну и куда вот -- да туда!")

    @gilenson.configure!(dash: false, dashglue: false, wordglue: false)

    assert_equal "Ну и куда вот &#8212; да туда!",
      @gilenson.process("Ну и куда вот -- да туда!")

    @gilenson.configure!(all: true)

    assert_equal "Ну&#160;и куда вот&#160;&#8212; да&#160;туда!",
      @gilenson.process("Ну и куда вот -- да туда!")

    @gilenson.configure!(all: false)

    assert_equal "Ну и куда вот -- да туда!",
      @gilenson.process("Ну и куда вот -- да туда!")
  end

  def test_glyph_override
    assert_equal "скажи, мне, ведь не&#160;даром! Москва, клеймённая пожаром. Французу отдана",
      @gilenson.process("скажи ,мне, ведь не даром !Москва, клеймённая пожаром .Французу отдана")

    @gilenson.glyph[:nbsp] = "&nbsp;"
    assert_equal "скажи, мне, ведь не&nbsp;даром! Москва, клеймённая пожаром. Французу отдана",
      @gilenson.process("скажи ,мне, ведь не даром !Москва, клеймённая пожаром .Французу отдана")
  end

  def test_raise_on_unknown_setting
    assert_raises(Gilenson::UnknownSetting) { @gilenson.configure!(bararara: true) }
  end

  def test_raise_on_unknown_setting_passed_to_process
    assert_raises(Gilenson::UnknownSetting) { @gilenson.process("s", bararara: true) }
  end

  def test_backslash_does_not_suppress_quote # http://pixel-apes.com/typografica/trako/13, но с латинскими кавычками
    assert_equal "&#8220;c:\\www\\sites\\&#8221;", @gilenson.process('"c:\www\sites\"')
  end

  def test_cpp
    assert_equal "C++-API", @gilenson.process("C++-API")
  end

  def test_raw_utf8_output
    @gilenson.configure!(raw_output: true)
    assert_equal "&#38442; Это просто «кавычки»",
      @gilenson.process('&#38442; Это просто "кавычки"')
  end

  def test_configure_alternate_names
    assert @gilenson.configure(raw_output: true)
    assert @gilenson.configure!(raw_output: true)
  end

  def test_customized_nobr
    @gilenson.glyph[:nob_open] = "[NOB]"
    @gilenson.glyph[:nob_close] = "[NOBC]"
    assert_equal "[NOB]3&#8211;12&#8211;30[NOBC]", @gilenson.process("3-12-30")
  end
end
