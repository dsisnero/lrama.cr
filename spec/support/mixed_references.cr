require "../../src/lrama"
require "json"

module MixedReferenceCases
  class Logger < Lrama::Logger
    getter messages = [] of String

    def warn(message : String)
      messages << message
      super
    end
  end

  def self.build(text : String)
    grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("mixed.y", text))).parse
    grammar.prepare
    grammar.validate!
    states = Lrama::States.new(grammar)
    states.compute
    {grammar, states}
  end
end
