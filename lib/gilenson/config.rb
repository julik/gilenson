# frozen_string_literal: true

# Настройки форматтера и таблица глифов, которыми он пользуется
class Gilenson::Config
  # Фильтры, каждый можно включать и выключать отдельно. Ключ :all относится только к ним.
  FILTERS = {
    "inches" => true,     # преобразовывать дюймы в знак дюйма
    "laquo" => true,      # кавычки-ёлочки
    "quotes" => true,     # кавычки-английские лапки
    "dash" => true,       # короткое тире
    "emdash" => true,     # длинное тире двумя минусами
    "initials" => true,   # тонкие шпации в инициалах
    "copypaste" => false, # замена "специальных" юникодных символов на entities
    "(c)" => true,        # знаки копирайтов и трейдмарков
    "acronyms" => true,   # акронимы с пояснениями - ЖЗЛ(Жизнь Замечательных Людей)
    "+-" => true,         # плюс-минус
    "degrees" => true,    # знак градуса
    "arrows" => true,     # стрелочки
    "dashglue" => true,   # слова с дефисом не разрывать
    "wordglue" => true,   # приклеивание предлогов, а также троеточия
    "spacing" => true,    # запятые и пробелы, перестановка
    "phones" => true      # телефоны, даты и диапазоны
  }.freeze

  MODES = {
    "html" => true,               # при false таги экранируются
    "raw_output" => true,         # при false глифы выводятся как entities, а не как символы UTF-8
    "skip_attr" => false,         # не трогать title и alt
    "skip_code" => true,          # не трогать содержимое <code>, <tt>, <pre> и <object>
    "enforce_en_quotes" => false, # только английские кавычки
    "enforce_ru_quotes" => false  # только русские кавычки (enforce_en_quotes при этом игнорируется)
  }.freeze

  SETTINGS = FILTERS.merge(MODES).freeze

  attr_accessor :settings, :glyph

  def initialize(options = {})
    @settings = SETTINGS.dup
    @glyph = Gilenson::GLYPHS.dup
    configure!(options)
  end

  def initialize_copy(other)
    super
    @settings = other.settings.dup
    @glyph = other.glyph.dup
  end

  def configure!(options)
    options = options.to_h.transform_keys(&:to_s)
    if options.key?("all")
      everything = options.delete("all") ? true : false
      FILTERS.each_key { |filter| @settings[filter] = everything }
    end

    unknown = options.keys - @settings.keys
    raise Gilenson::UnknownSetting, "Unknown settings: #{unknown.join(", ")}" if unknown.any?

    options.each { |setting, value| @settings[setting] = value ? true : false }
    self
  end

  def with(options)
    dup.configure!(options)
  end

  def [](setting)
    @settings.fetch(setting)
  end
end
