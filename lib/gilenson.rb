# frozen_string_literal: true

# Обработчик типографских символов в HTML согласно общепринятым правилам.
#
#   Gilenson.new.process('И вот они таки "приехали"') #=> "И&#160;вот они&#160;таки &#171;приехали&#187;"
class Gilenson
  # Выбрасывается если форматтеру задается неизвестная настройка
  class UnknownSetting < ArgumentError
  end

  require_relative "gilenson/version"
  require_relative "gilenson/glyphs"
  require_relative "gilenson/config"
  require_relative "gilenson/atoms"
  require_relative "gilenson/paragraph"
  require_relative "gilenson/quotes"
  require_relative "gilenson/typesetter"
  require_relative "gilenson/document"
  require_relative "gilenson/string_formatting"

  # Первым аргументом можно передать текст для to_html, последним - хеш настроек
  def initialize(*args)
    @text = args.first if args.first.is_a?(String)
    @config = Config.new(args.last.is_a?(Hash) ? args.last : {})
  end

  # Настраивает форматтер ассоциированным хешем
  #   formatter.configure!(dash: true, wordglue: false)
  def configure!(options = {})
    @config.configure!(options)
    self
  end
  alias_method :configure, :configure!

  # Таблица глифов этого форматтера, ее можно менять
  #   formatter.glyph[:nbsp] = "&nbsp;"
  def glyph = @config.glyph

  def glyph=(table)
    @config.glyph = table
  end

  def settings = @config.settings

  Config::SETTINGS.each_key do |setting|
    next unless setting.match?(/\A\w+\z/)

    define_method(setting) { @config[setting] }
    define_method(:"#{setting}=") { |value| @config.configure!(setting => value) }
  end

  # Обрабатывает текст. Переданные настройки действуют только на этот вызов.
  def process(text, options = {})
    config = @config.with(options)
    format(text, config, Config::FILTERS.keys.select { |filter| config[filter] })
  end

  # Обрабатывает текст, присвоенный форматтеру при создании
  def to_html(options = {})
    process(@text, options)
  end

  # Применяет к тексту один фильтр, независимо от того, включен ли он в настройках
  #   formatter.apply(:wordglue, "Вот так") #=> "Вот&#160;так"
  def apply(filter, text)
    filter = filter.to_s
    raise UnknownSetting, "Unknown filter: #{filter}" unless Config::FILTERS.key?(filter)

    format(text, @config.with(:all => false, filter => true), [filter])
  end

  private

  def format(text, config, filters)
    text.nil? ? "" : Document.new(config, filters).process(text)
  end
end

String.include(Gilenson::StringFormatting)
