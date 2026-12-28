# frozen_string_literal: true

# Расставляет кавычки и знаки дюйма. Открытые кавычки лежат в стеке, поэтому закрывающая всегда того же вида, что и
# открывающая, а лишние остаются как есть.
class Gilenson::Quotes
  PAIRS = {
    ru: [:laquo, :raquo],
    en: [:ldquo, :rdquo],
    none: nil
  }.freeze
  OPENING_BRACKETS = ["(", "[", "{", "«", "„", "“", "—", "–"].freeze
  DASHES_AND_OPENERS = [:laquo, :ldquo, :ndash, :mdash, :nbsp].freeze

  def initialize(filters, config)
    @inches = filters.include?("inches")
    @ru = filters.include?("laquo")
    @en = filters.include?("quotes")
    @enforce = if config["enforce_ru_quotes"]
      :ru
    elsif config["enforce_en_quotes"]
      :en
    end
  end

  def apply(paragraph)
    stack = []
    paragraph.each do |token|
      next unless token.punct?('"')

      if @inches && inch?(token, stack)
        token.become(:inch)
      elsif opening?(token, stack)
        style = style_for(token)
        stack.push(style)
        token.become(PAIRS[style].first) if PAIRS[style]
      elsif stack.any?
        style = stack.pop
        token.become(PAIRS[style].last) if PAIRS[style]
      end
    end
  end

  private

  def inch?(token, stack)
    number = token.prev
    return false unless number&.digits? && number.text.length < 3

    if number.prev&.punct?(".", ",") && number.prev.prev&.digits?
      number = number.prev.prev
      return false if number.text.length > 2
    end
    before = number.prev
    return false unless before.nil? || before.space? || before.punct?("(") || before.type == :glyph || before.type == :atom

    stack.empty? || quotes_in_a_row(token, stack.length + 1) > stack.length
  end

  def quotes_in_a_row(token, limit)
    count = 0
    while token&.punct?('"') && count < limit
      count += 1
      token = token.next
    end
    count
  end

  def opening?(token, stack)
    return false unless starts_content?(token)

    before = token.prev
    closed_tag = false
    while before&.tag?
      return true if before.type == :open
      closed_tag = true
      before = before.prev
    end

    return true if before.nil? || before.space?
    return true if before.punct?(*OPENING_BRACKETS) || before.glyph?(*DASHES_AND_OPENERS)

    stack.empty? && (closed_tag || [:opaque, :atom].include?(before.type) || before.punct?("-", "/", ">"))
  end

  def starts_content?(token)
    after = token.next
    after = after.next while after&.tag?
    return false if after.nil?
    return true if [:word, :url, :opaque].include?(after.type) || after.punct?("(", "«", "„", "~")

    after.punct?(".", ":", "-", "/", "#", "+", "$", "№") && !(after.next.nil? || after.next.space? || after.next.punct?('"'))
  end

  # Английскими считаем кавычки, внутри которых до следующей кавычки есть латиница и нет кириллицы
  def style_for(token)
    return @enforce if @enforce

    if language_after(token) == :en
      return :en if @en
    end
    @ru ? :ru : :none
  end

  def language_after(token)
    latin = false
    token = token.next
    until token.nil? || token.punct?('"')
      if token.word? || token.type == :url
        return :ru if token.text.match?(/\p{Cyrillic}/)
        latin ||= token.text.match?(/\p{Latin}/)
      end
      token = token.next
    end
    latin ? :en : :ru
  end
end
