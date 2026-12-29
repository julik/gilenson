# frozen_string_literal: true

# Парсер HTML раскрывает entities, а CDATA вне SVG и MathML вообще считает комментарием. Нам же нужно вернуть
# их такими, какими они приехали, а таблица глифов может содержать что угодно, вплоть до тагов. Поэтому на время
# обработки все это становится одиночными символами из Private Use Area, которые для парсера просто текст.
class Gilenson::Atoms
  MARKUP = {
    sup_open: "<sup>",
    sup_close: "</sup>",
    abbr_open: '<abbr title="',
    abbr_middle: '">',
    abbr_close: "</abbr>"
  }.freeze

  FIRST = 0xF0000
  NAMES = [*Gilenson::GLYPHS.keys, *MARKUP.keys].freeze
  CHARS = NAMES.each_with_index.to_h { |name, i| [name, [FIRST + i].pack("U")] }.freeze
  NAMES_BY_CHAR = CHARS.invert.freeze
  CODEPOINTS = [*(FIRST + NAMES.length)..0xFFFFD, *0x100000..0x10FFFD].freeze # последние два в каждой плоскости - noncharacters

  ATOM = /[\u{F0000}-\u{FFFFD}\u{100000}-\u{10FFFD}]/
  PROTECTED = /<!--.*?-->|<!\[CDATA\[.*?\]\]>|&(?:#\d+|#x\h+|[a-z][a-z0-9]*);|#{ATOM}/mi
  ESCAPED = /&(?:amp|lt|gt|quot|nbsp);/
  NUMERIC_ENTITY = /\A&#(\d+);\z/
  MARKUP_SIGNIFICANT = %w[& < > "].freeze

  def self.[](name)
    CHARS.fetch(name)
  end

  def initialize(config)
    @glyph = config.glyph
    @raw_output = config["raw_output"]
    @copypaste = config["copypaste"]
    @sources = {}
    @chars = {}
  end

  # Заменяет одним символом фрагмент, который должен попасть в вывод без изменений
  def store(source)
    @chars[source] ||= begin
      char = [CODEPOINTS.fetch(@chars.length)].pack("U")
      @sources[char] = source
      char
    end
  end

  def protect(html)
    html.gsub(PROTECTED) do |fragment|
      fragment.start_with?("<!--") ? protect_literals(fragment) : store(fragment)
    end
  end

  # Символы из Private Use Area, которые уже были в тексте, не должны сойти за наши
  def protect_literals(text)
    text.gsub(ATOM) { |char| store(char) }
  end

  def restore(text)
    text.gsub(ATOM) { |char| @sources.fetch(char) }
  end

  def render(html)
    pattern = @copypaste ? Regexp.union(ATOM, ESCAPED, *Gilenson::VERBATIM_GLYPHS.keys) : Regexp.union(ATOM, ESCAPED)
    html.gsub(pattern) { |match| expand(match) }
  end

  private

  def expand(match)
    if (name = NAMES_BY_CHAR[match])
      MARKUP[name] || glyph(name)
    elsif (name = Gilenson::VERBATIM_GLYPHS[match])
      glyph(name)
    else
      entity(@sources.fetch(match, match))
    end
  end

  def entity(source)
    name = Gilenson::FORBIDDEN_NUMERIC_ENTITIES[source] || source[/\A&([a-z]\w*);\z/i, 1]&.to_sym
    return glyph(name) if name && @glyph.key?(name)
    return raw(source) if @raw_output && Gilenson::GLYPHS.value?(source)

    source
  end

  def glyph(name)
    value = @glyph.fetch(name)
    @raw_output ? raw(value) : value
  end

  def raw(value)
    codepoint = value[NUMERIC_ENTITY, 1] or return value
    char = [codepoint.to_i].pack("U")
    MARKUP_SIGNIFICANT.include?(char) ? value : char
  end
end
