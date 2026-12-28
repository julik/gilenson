# frozen_string_literal: true

require "strscan"

# Абзац - последовательность токенов, собранная из всех текстовых нод одного блока. Таги внутри абзаца тоже
# становятся токенами, поэтому кавычка, открытая до <b>, может закрыться после него.
class Gilenson::Paragraph
  URL = %r{(?:https?|ftp)://[^\s"<>«»\p{Co}]*[\p{L}\p{N}/]}i
  WORD = /[\p{L}\p{M}\p{N}]+/
  SPACE = /[ \t\r\n\f]+/

  Run = Struct.new(:markup, :writer)

  # Типы: :space, :word, :url, :punct, :glyph, :atom, :opaque (нетекстовое содержимое), :open и :close (таги)
  class Token
    attr_accessor :type, :text, :run, :prev, :next

    def initialize(type, text, run)
      @type = type
      @text = text
      @run = run
    end

    def space? = type == :space

    def word? = type == :word

    def tag? = type == :open || type == :close

    def digits? = word? && text.match?(/\A[0-9]+\z/)

    def punct?(*chars) = type == :punct && chars.include?(text)

    def glyph?(*names) = type == :glyph && names.any? { |name| Gilenson::Atoms[name] == text }

    def become(name)
      @type = :glyph
      @text = Gilenson::Atoms[name]
    end
  end

  attr_reader :first, :last

  # Блок получит обработанный текст. markup говорит, можно ли вставлять в этот текст таги.
  def add_text(text, markup: true, &writer)
    run = Run.new(markup, writer)
    scanner = StringScanner.new(text)
    until scanner.eos?
      if scanner.scan(SPACE)
        append(:space, scanner.matched, run)
      elsif scanner.scan(URL)
        append(:url, scanner.matched, run)
      elsif scanner.scan(WORD)
        append(:word, scanner.matched, run)
      else
        char = scanner.getch
        append(Gilenson::Atoms::ATOM.match?(char) ? :atom : :punct, char, run)
      end
    end
  end

  def add_boundary(type)
    append(type, "", nil)
  end

  def each
    token = @first
    while token
      yield token
      token = token.next
    end
  end

  def insert_before(token, name)
    link(token.prev, glyph_token(name, token.run), token)
  end

  def insert_after(token, name)
    link(token, glyph_token(name, token.run), token.next)
  end

  def move_after(token, anchor)
    delete(token)
    link(anchor, token, anchor.next)
  end

  # У удаленного токена остается ссылка на следующий, чтобы each мог продолжить с этого места
  def delete(token)
    token.prev ? token.prev.next = token.next : @first = token.next
    token.next ? token.next.prev = token.prev : @last = token.prev
    token
  end

  def write
    texts = {}.compare_by_identity
    each { |token| (texts[token.run] ||= +"") << token.text if token.run }
    texts.each { |run, text| run.writer.call(text) }
  end

  private

  def append(type, text, run)
    link(@last, Token.new(type, text, run), nil)
  end

  def glyph_token(name, run)
    Token.new(:glyph, Gilenson::Atoms[name], run)
  end

  def link(before, token, after)
    token.prev = before
    token.next = after
    before ? before.next = token : @first = token
    after ? after.prev = token : @last = token
    token
  end
end
