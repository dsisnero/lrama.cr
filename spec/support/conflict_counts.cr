require "json"
require "../../src/lrama"

module ConflictCountCases
  def self.build(text : String, lr_type : String = "lalr")
    grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("conflict_counts.y", "%define lr.type #{lr_type}\n#{text}"))).parse
    grammar.prepare
    grammar.validate!
    states = Lrama::States.new(grammar)
    states.compute
    states.compute_ielr if lr_type == "ielr"
    {grammar, states}
  end

  def self.target(states)
    states.states.find { |state| state.reduces.size == 2 } || raise "Missing two-reduction state"
  end
end
