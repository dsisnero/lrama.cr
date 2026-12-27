require "../../src/lrama/runtime"
{% if flag?(:use_logos_generated_lexer) %}
  require "logos"
{% end %}
puts {{ @top_level.constants.map(&.stringify) }}.join('\n')
