require "../../src/lrama"
require "json"

module AnalysisReports
  def self.build(source : String, mode : String, tracer : Lrama::Tracer = Lrama::Tracer.new)
    grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("analysis.y", source))).parse
    grammar.define["lr.type"] = mode
    grammar.prepare
    grammar.validate!
    states = Lrama::States.new(grammar, tracer)
    states.compute
    states.compute_ielr if mode == "ielr"
    {grammar, states}
  end

  def self.tables(grammar : Lrama::Grammar, states : Lrama::States)
    table = Lrama::TableBuilder.new(states, grammar).to_tables
    {table.yypact, table.yypgoto, table.yydefact, table.yydefgoto, table.yytable, table.yycheck,
     table.yyr1, table.yyr2, table.yylast, table.yypact_ninf, table.yytable_ninf, table.yyfinal}.to_json
  end
end
