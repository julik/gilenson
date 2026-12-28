# frozen_string_literal: true

require "nokogiri"

# Проезжается по дереву документа и собирает из текстовых нод абзацы, которые отдает наборщику
class Gilenson::Document
  WHOLE_DOCUMENT = /\A(?:<\?xml.*?\?>|<!--.*?-->|\s)*<(?:!doctype|html|head|body)\b/mi

  # Без правильного контекста HTML5-парсер выбросит таги таблицы, если самой таблицы во фрагменте нет
  TABLE_CONTEXTS = {
    "tr" => "tbody",
    "td" => "tr",
    "th" => "tr",
    "thead" => "table",
    "tbody" => "table",
    "tfoot" => "table",
    "caption" => "table",
    "colgroup" => "table",
    "col" => "colgroup"
  }.freeze
  FIRST_TAG = /\A(?:<!--.*?-->|\s)*<([a-z]+)\b/mi

  BLOCKS = %w[
    address article aside blockquote body caption center col colgroup dd details dialog dir div dl dt fieldset
    figcaption figure footer form frameset h1 h2 h3 h4 h5 h6 head header hgroup hr html legend li main menu nav
    ol optgroup option p pre search section select summary table tbody td template tfoot th thead title tr ul
  ].to_set.freeze
  CODE = %w[code tt pre object].to_set.freeze
  UNESCAPED = %w[script style xmp iframe noembed noframes plaintext].to_set.freeze # сериализуются как есть
  UNTOUCHABLE = (UNESCAPED | %w[textarea svg math]).freeze
  EMPTY = %w[br img input wbr embed].to_set.freeze
  WITHOUT_MARKUP = %w[title option nobr].to_set.freeze
  ATTRIBUTES = %w[title alt].freeze

  def initialize(config, filters)
    @config = config
    @atoms = Gilenson::Atoms.new(config)
    @typesetter = Gilenson::Typesetter.new(filters, config)
  end

  def process(source)
    source = source.encode(Encoding::UTF_8).gsub(/\A[[:space:]]+|[[:space:]]+\z/, "")
    @atoms.render(@config["html"] ? process_html(source) : process_plain(source))
  end

  private

  def process_plain(source)
    typeset(@atoms.protect_literals(source)).gsub(/[&<>]/, "&" => "&amp;", "<" => "&lt;", ">" => "&gt;")
  end

  def process_html(source)
    tree = parse(@atoms.protect(source))
    seal(tree)
    @paragraph = Gilenson::Paragraph.new
    walk(tree, true)
    finish_paragraph
    tree.to_html
  end

  def parse(html)
    return Nokogiri::HTML5.parse(html) if html.match?(WHOLE_DOCUMENT)

    context = TABLE_CONTEXTS.fetch(html[FIRST_TAG, 1].to_s.downcase, "body")
    Nokogiri::HTML5.fragment(html, context: context)
  end

  # Содержимое комментариев и скриптов сериализатор не экранирует, так что его нужно спрятать целиком
  def seal(tree)
    tree.traverse do |node|
      next unless node.comment? || UNESCAPED.include?(node.name)

      node.content = @atoms.store(@atoms.restore(node.content)) unless node.content.empty?
    end
  end

  def walk(parent, markup)
    parent.children.each do |node|
      if node.text?
        @paragraph.add_text(node.content, markup: markup) { |text| node.content = text }
      elsif node.element?
        walk_element(node, markup)
      else
        @paragraph.add_boundary(:opaque)
      end
    end
  end

  def walk_element(node, markup)
    block = BLOCKS.include?(node.name)
    finish_paragraph if block

    if UNTOUCHABLE.include?(node.name) || (@config["skip_code"] && CODE.include?(node.name))
      @paragraph.add_boundary(:opaque) unless block
      return
    end

    process_attributes(node) unless @config["skip_attr"]
    if EMPTY.include?(node.name)
      @paragraph.add_boundary(:opaque)
      return
    end

    @paragraph.add_boundary(:open) unless block
    walk(node, markup && !WITHOUT_MARKUP.include?(node.name) && !node.classes.include?("nobr"))
    block ? finish_paragraph : @paragraph.add_boundary(:close)
  end

  def finish_paragraph
    @typesetter.apply(@paragraph).write
    @paragraph = Gilenson::Paragraph.new
  end

  def process_attributes(node)
    ATTRIBUTES.each { |name| node[name] = typeset(node[name], markup: false) if node[name] }
  end

  def typeset(text, markup: true)
    result = ""
    paragraph = Gilenson::Paragraph.new
    paragraph.add_text(text, markup: markup) { |processed| result = processed }
    @typesetter.apply(paragraph).write
    result
  end
end
