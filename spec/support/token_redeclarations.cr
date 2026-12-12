require "../../src/lrama"
require "json"

module TokenRedeclarationCases
  class Logger < Lrama::Logger
    getter messages = [] of String

    def warn(message : String)
      messages << message
      super
    end
  end

  def self.build(text : String, path : String = "redeclarations.y")
    grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new(path, text))).parse
    grammar.prepare
    grammar.validate!
    states = Lrama::States.new(grammar)
    states.compute
    {grammar, states}
  end

  def self.text(entry : JSON::Any)
    "#{entry["declarations"].as_s}\n%%\nstart: #{entry["start"].as_s};\n"
  end

  def self.snapshot(grammar : Lrama::Grammar)
    grammar.terms.map { |term| {term.name, term.number, term.token_id, term.alias_name} }
  end
end
