# frozen_string_literal: true

class Gilenson
  # Глифы, использующиеся в подстановках по умолчанию
  GLYPHS = {
    quot: "&#34;",      # quotation mark
    amp: "&#38;",       # ampersand
    apos: "&#39;",      # apostrophe
    gt: "&#62;",        # greater-than sign
    lt: "&#60;",        # less-than sign
    nbsp: "&#160;",     # no-break space
    sect: "&#167;",     # section sign
    copy: "&#169;",     # copyright sign
    laquo: "&#171;",    # left-pointing double angle quotation mark
    reg: "&#174;",      # registered sign
    deg: "&#176;",      # degree sign
    plusmn: "&#177;",   # plus-minus sign
    para: "&#182;",     # pilcrow sign
    middot: "&#183;",   # middle dot
    raquo: "&#187;",    # right-pointing double angle quotation mark
    ndash: "&#8211;",   # en dash
    mdash: "&#8212;",   # em dash
    lsquo: "&#8216;",   # left single quotation mark
    rsquo: "&#8217;",   # right single quotation mark
    ldquo: "&#8220;",   # left double quotation mark
    rdquo: "&#8221;",   # right double quotation mark
    bdquo: "&#8222;",   # double low-9 quotation mark
    bull: "&#8226;",    # bullet
    hellip: "&#8230;",  # horizontal ellipsis
    numero: "&#8470;",  # numero sign
    trade: "&#8482;",   # trade mark sign
    minus: "&#8722;",   # minus sign
    inch: "&#8243;",    # double prime (не путать с кавычками!)
    thinsp: "&#8201;",  # thin space
    larr: "&#8592;",    # leftwards arrow
    rarr: "&#8594;",    # rightwards arrow
    nob_open: '<span class="nobr">', # открывающий блок без переноса слов
    nob_close: "</span>" # закрывающий блок без переноса слов
  }.freeze

  # Нормальные "типографские" символы в UTF-виде. Набраны кодпойнтами, потому что половину из них не видно.
  VERBATIM_GLYPHS = {
    0x00A0 => :nbsp,
    0x00AB => :laquo,
    0x00BB => :raquo,
    0x00A7 => :sect,
    0x00A9 => :copy,
    0x00AE => :reg,
    0x00B0 => :deg,
    0x00B1 => :plusmn,
    0x00B6 => :para,
    0x00B7 => :middot,
    0x2013 => :ndash,
    0x2014 => :mdash,
    0x2018 => :lsquo,
    0x2019 => :rsquo,
    0x201C => :ldquo,
    0x201D => :rdquo,
    0x201E => :bdquo,
    0x2022 => :bull,
    0x2026 => :hellip,
    0x2116 => :numero,
    0x2122 => :trade,
    0x2212 => :minus,
    0x2009 => :thinsp,
    0x2033 => :inch,
    0x2190 => :larr,
    0x2192 => :rarr
  }.transform_keys { |codepoint| [codepoint].pack("U") }.freeze

  # Кто придумал &#147;? Не учите людей плохому...
  # Привет А.Лебедеву http://www.artlebedev.ru/kovodstvo/62/
  # Молодец mash!
  FORBIDDEN_NUMERIC_ENTITIES = {
    "&#132;" => :bdquo,
    "&#133;" => :hellip,
    "&#146;" => :apos,
    "&#147;" => :ldquo,
    "&#148;" => :rdquo,
    "&#149;" => :bull,
    "&#150;" => :ndash,
    "&#151;" => :mdash,
    "&#153;" => :trade
  }.freeze
end
