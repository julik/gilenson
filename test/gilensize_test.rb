# frozen_string_literal: true

require "test_helper"
require "open3"
require "rbconfig"

class GilensizeTest < Minitest::Test
  def test_reads_standard_input_as_a_whole
    assert_equal "<p>«раз\nдва»</p>\n", gilensize("<p>\"раз\nдва\"</p>")
    assert_equal "«раз»\n", gilensize('"раз"', "--raw")
    assert_equal "«раз»\n", gilensize('"раз"')
    assert_equal "&#171;раз&#187;\n", gilensize('"раз"', "--no-raw")
    assert_equal "&#60;b&#62;\n", gilensize("<b>", "--plain")
  end

  private

  def gilensize(input, *options)
    root = File.expand_path("..", __dir__)
    env = {"LC_ALL" => "C.UTF-8"}
    output, status = Open3.capture2(env, RbConfig.ruby, "-I#{root}/lib", "#{root}/exe/gilensize", *options, stdin_data: input)
    assert status.success?
    output.force_encoding(Encoding::UTF_8)
  end
end
