require "../../src/lrama"
require "json"

module ImplicitEmptyCases
  class Logger < Lrama::Logger
    getter messages = [] of String

    def warn(message : String)
      messages << message
      super
    end
  end

  def self.parse(text : String, path : String = "empty.y")
    Lrama::GrammarParser.new(Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new(path, text))).parse
  end

  def self.prepare(grammar : Lrama::Grammar)
    grammar.prepare
    grammar.validate!
    states = Lrama::States.new(grammar)
    states.compute
    states
  end

  def self.snapshot(grammar : Lrama::Grammar)
    grammar.rule_builders.map do |builder|
      location = builder.lhs_location
      {builder.lhs.try(&.name), builder.lhs_alias_name, builder.line,
       location.try { |loc| {loc.first_line, loc.first_column, loc.last_line, loc.last_column} },
       builder.rhs.map(&.class.name), builder.action.try(&.code.s_value)}
    end
  end
end
