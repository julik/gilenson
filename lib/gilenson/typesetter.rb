# frozen_string_literal: true

# Применяет к абзацу включенные фильтры. Каждый фильтр - проход по токенам, правящий их на месте.
class Gilenson::Typesetter
  # Порядок важен: кавычки должны стоять до приклеивания слов, телефоны - до слов с дефисами
  RULES = {
    spacing: %w[spacing],
    quotes: %w[quotes laquo inches],
    arrows: %w[arrows],
    dashes: %w[dash emdash],
    copymarks: %w[(c)],
    plusmin: %w[+-],
    degrees: %w[degrees],
    phones: %w[phones],
    wordglue: %w[wordglue],
    dashglue: %w[dashglue],
    initials: %w[initials],
    ellipsises: %w[wordglue],
    acronyms: %w[acronyms]
  }.freeze

  tokenize = ->(abbreviation) { abbreviation.scan(/\p{L}+|\./) }
  GLUE_LEFT = %w[рис. табл. см. им. ул. пер. кв. офис оф. г.].map(&tokenize).freeze
  GLUE_RIGHT = %w[руб. коп. у.е. мин.].map(&tokenize).freeze

  PHONE_SHAPES = [[3, 2, 2], [2, 2, 2], [3, 2], [2, 3]].freeze
  DATE_SHAPE = [4, 2, 2].freeze
  COPYRIGHT = %w[c с].freeze # латинская и русская
  TRADEMARK = %w[tm тм].freeze
  TRAILING_PUNCTUATION = %w[) \] ! ? , . ;].freeze
  UNPRINTABLE_IN_ATTRIBUTE = [:nob_open, :nob_close, :sup_open, :sup_close].freeze

  def initialize(filters, config)
    @filters = filters.to_set
    @config = config
    @rules = RULES.select { |_, settings| settings.any? { |setting| @filters.include?(setting) } }.keys
  end

  def apply(paragraph)
    @paragraph = paragraph
    @rules.each { |rule| send(rule) }
    paragraph
  end

  private

  def each(&block) = @paragraph.each(&block)

  # " ,слово" => ", слово", " !Слово" => "! Слово"
  def spacing
    each do |space|
      next unless space.space? && space.prev

      last = last_misplaced_mark(space) or next
      (last.next.nil? || last.next.space?) ? @paragraph.delete(space) : @paragraph.move_after(space, last)
    end
  end

  def last_misplaced_mark(space)
    if space.next&.punct?(",")
      last_of_series(space.next, ",")
    elsif space.next&.punct?(".", "?", "!")
      last = last_of_series(space.next, ".", "?", "!")
      following = last.next&.space? ? last.next.next : last.next
      last if following&.word? && following.text.match?(/\A[А-ЯЁA-Z]/)
    end
  end

  def last_of_series(token, *chars)
    token = token.next while token.next&.punct?(*chars)
    token
  end

  def quotes
    Gilenson::Quotes.new(@filters, @config).apply(@paragraph)
  end

  def arrows
    each do |token|
      next unless edge_or_space?(token.prev)

      if token.punct?("<") && token.next&.punct?("-") && edge_or_space?(token.next.next)
        merge(token, 2, :larr)
      elsif token.punct?("-") && token.next&.punct?(">") && edge_or_space?(token.next.next)
        merge(token, 2, :rarr)
      end
    end
  end

  def dashes
    each do |token|
      next unless token.punct?("-") && dash_can_follow?(token.prev)

      if token.next&.space?
        token.become(:ndash) if @filters.include?("dash")
      elsif token.next&.punct?("-") && token.next.next&.space?
        merge(token, 2, :mdash) if @filters.include?("emdash")
      end
    end
  end

  def dash_can_follow?(token)
    token && (token.space? || token.type == :atom || token.type == :glyph || token.punct?("\u00A0"))
  end

  def copymarks
    each do |token|
      next unless token.punct?("(") && token.next&.word? && token.next.next&.punct?(")")

      after = token.next.next.next
      case token.next.text.downcase
      when *COPYRIGHT
        # (с) в конце фразы скорее всего пункт списка
        merge(token, 3, :copy) if after && !after.punct?(".", ",", ";", ":")
      when *TRADEMARK
        merge(token, 3, :trade)
      when "p"
        merge(token, 3, :sect)
      when "r"
        merge(token, 3, :reg)
        wrap(token, token, :sup_open, :sup_close)
      end
    end
  end

  def plusmin
    each do |token|
      next unless token.punct?("+") && token.next&.punct?("-")
      next if token.prev&.punct?("+") || token.next.next&.punct?("-", ">")

      merge(token, 2, :plusmn)
    end
  end

  def degrees
    each do |token|
      next unless token.punct?("^") && token.prev&.digits?
      next unless token.next&.word? && token.next.text.match?(/\A[FCС]\z/)

      number = token.prev
      number = number.prev.prev if number.prev&.punct?(".", ",") && number.prev.prev&.digits?
      sign = number.prev
      sign.become(:ndash) if sign&.punct?("-") && !sign.prev&.word?
      token.become(:deg)
    end
  end

  def phones
    token = @paragraph.first
    while token
      last = phone_with_code(token) || number_range(token)
      token = last ? last.next : token.next
    end
  end

  # (495) 123-45-67
  def phone_with_code(bracket)
    return unless bracket.punct?("(")

    closing = bracket.next
    closing = closing.next while closing && (closing.digits? || closing.punct?("+", "-"))
    return unless closing&.punct?(")") && closing.prev != bracket

    start = closing.next&.space? ? closing.next.next : closing.next
    groups = hyphenated(start, &:digits?) or return
    return unless PHONE_SHAPES.include?(groups.map { |group| group.text.length })

    space = closing.next.space? ? closing.next : @paragraph.insert_after(closing, :nbsp)
    space.become(:nbsp)
    join_with_ndash(groups)
    wrap(bracket, groups.last)
    groups.last
  end

  # 3-12-30, 2004-2005, 2004-12-30 12:45:00
  def number_range(token)
    return if token.prev&.punct?("-")

    groups = hyphenated(token, &:digits?) or return
    return if groups.last.next&.punct?("-") # Ту-154-Б

    last = time_after(groups) || groups.last
    groups.last.next.become(:nbsp) if last != groups.last
    join_with_ndash(groups)
    wrap(groups.first, last)
    last
  end

  def time_after(groups)
    return unless groups.map { |group| group.text.length } == DATE_SHAPE && groups.last.next&.space?

    tokens = [groups.last.next.next]
    4.times { tokens << tokens.last&.next }
    time = tokens.compact.map(&:text).join
    tokens.last if tokens.all? && time.match?(/\A\d\d:\d\d:\d\d\z/)
  end

  def join_with_ndash(groups)
    groups[..-2].each { |group| group.next.become(:ndash) }
  end

  # Возвращает слова, соединенные дефисами, если их хотя бы два
  def hyphenated(token)
    return unless token && yield(token)

    groups = [token]
    while token.next&.punct?("-") && token.next.next && yield(token.next.next)
      token = token.next.next
      groups << token
    end
    groups if groups.length > 1
  end

  # Сначала приклеиваем короткие слова, и только затем трехбуквенные: "и шли шли шли" => "и_шли шли_шли"
  def wordglue
    glue_words(1..2)
    glue_words(3..3)
    glue_last_word
    each do |token|
      next unless token.word? && edge_or_space?(token.prev)

      if (last = match_abbreviation(token, GLUE_LEFT))
        last.next.become(:nbsp) if last.next&.space? && last.next.next
      elsif token.prev && match_abbreviation(token, GLUE_RIGHT)
        token.prev.become(:nbsp)
      end
    end
  end

  def glue_words(length)
    each do |token|
      next unless token.word? && length.cover?(token.text.length) && edge_or_space?(token.prev)

      token.next.become(:nbsp) if token.next&.space? && token.next.next
    end
  end

  # Короткое слово не должно повиснуть в одиночестве на последней строке
  def glue_last_word
    token = @paragraph.last
    token = token.prev while token && (token.space? || token.type == :close)
    3.times { token = token.prev if token && (token.type == :glyph || token.punct?(*TRAILING_PUNCTUATION)) }
    return unless token&.word? && token.text.length < 3

    token.prev.become(:nbsp) if token.prev&.space? && token.prev.prev
  end

  def match_abbreviation(token, abbreviations)
    abbreviations.each do |parts|
      last = match_texts(token, parts)
      return last if last && !last.next&.word?
    end
    nil
  end

  def match_texts(token, texts)
    last = nil
    matched = texts.all? do |text|
      last = last ? last.next : token
      last && last.text.downcase == text
    end
    last if matched
  end

  def dashglue
    token = @paragraph.first
    while token
      if (groups = hyphenated(token, &:word?))
        wrap(groups.first, groups.last)
        token = groups.last
      end
      token = token.next
    end
  end

  # П. И. Петров => П.И.&thinsp;Петров
  def initials
    each do |token|
      next unless initial?(token)

      second = skip_space(token.next.next)
      next unless initial?(second)

      surname = skip_space(second.next.next)
      next unless surname&.word? && surname.text.match?(/\A[А-ЯЁ][а-яё]/)

      @paragraph.delete(second.prev) if second.prev.space?
      @paragraph.delete(surname.prev) if surname.prev.space?
      @paragraph.insert_before(surname, :thinsp)
    end
  end

  def initial?(token)
    token&.word? && token.text.match?(/\A[А-ЯЁ]\z/) && token.next&.punct?(".")
  end

  def skip_space(token)
    token&.space? ? token.next : token
  end

  def ellipsises
    each do |token|
      merge(token, 3, :hellip) if [token, token.next, token.next&.next].all? { |dot| dot&.punct?(".") }
    end
  end

  # БСЭ(Большая советская энциклопедия)
  def acronyms
    token = @paragraph.first
    while token
      bracket = token.next
      unless token.word? && token.text.match?(/\A[A-ZА-ЯЁ][A-ZА-ЯЁ0-9]{2,}\z/) && bracket&.punct?("(")
        token = token.next
        next
      end

      closing = bracket.next
      closing = closing.next until closing.nil? || closing.run.nil? || closing.punct?(")")
      if closing&.run && closing.prev != bracket
        explain_acronym(token, bracket, closing)
      end
      token = closing
    end
  end

  def explain_acronym(acronym, bracket, closing)
    if @config["raw_output"]
      @paragraph.insert_after(acronym, :thinsp)
    elsif acronym.run.markup
      @paragraph.insert_before(acronym, :abbr_open)
      explanation = bracket.next
      until explanation == closing
        following = explanation.next
        @paragraph.delete(explanation)
        unless explanation.glyph?(*UNPRINTABLE_IN_ATTRIBUTE)
          explanation.become(:quot) if explanation.punct?('"')
          @paragraph.move_after(explanation, acronym.prev)
        end
        explanation = following
      end
      @paragraph.insert_before(acronym, :abbr_middle)
      @paragraph.delete(bracket)
      closing.become(:abbr_close)
    end
  end

  def edge_or_space?(token)
    token.nil? || token.space?
  end

  # Заменяет count токенов начиная с данного одним глифом
  def merge(token, count, name)
    (count - 1).times { @paragraph.delete(token.next) }
    token.become(name)
  end

  def wrap(first, last, opening = :nob_open, closing = :nob_close)
    return unless first.run.markup

    @paragraph.insert_before(first, opening)
    @paragraph.insert_after(last, closing)
  end
end
