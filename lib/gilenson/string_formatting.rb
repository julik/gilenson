# frozen_string_literal: true

module Gilenson::StringFormatting
  # Форматирует строку. Все дополнительные опции передаются форматтеру.
  def gilensize(options = {})
    Gilenson.new(options).process(self)
  end
end
