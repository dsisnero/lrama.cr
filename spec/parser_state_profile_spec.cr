require "./spec_helper"

private def build_state_profile_tables(text : String)
  file = Lrama::Lexer::GrammarFile.new("state_profiles.crg", text)
  ast = Lrama::Crg::Parser.new(file).parse
  grammar = Lrama::Crg::Lowerer.new(ast, file, {} of String? => String?, false).lower
  grammar.prepare
  grammar.validate!
  states = Lrama::States.new(grammar)
  states.compute
  table = Lrama::TableBuilder.new(states, grammar)
  {grammar, states, table}
end

private def state_profile_crg : String
  <<-CRG
    grammar StateProfiles
      start start
      tokens do
        token ANGLE : String = ">"
        token RSHIFT : String = ">>"
      end
      rule start : String
        | a: ANGLE, r: RSHIFT => a + r
        | r: RSHIFT => r
      end
    end
    CRG
end

describe Lrama::TableBuilder do
  it "computes state token profiles matching shift actions for every state" do
    grammar, states, table = build_state_profile_tables(state_profile_crg)
    expected = Array.new(states.states.size) { [] of Int32 }
    states.states.each do |state|
      symbols = [] of Int32
      states.terms.each do |term|
        number = term.number
        next unless number
        base = table.yypact[state.id]
        index = base + number
        value = if base != table.yypact_ninf && index >= 0 && index <= table.yylast && table.yycheck[index]? == number
                  table.yytable[index] == table.yytable_ninf ? 0 : table.yytable[index]
                else
                  -table.yydefact[state.id]
                end
        symbols << number if value > 0
      end
      symbols.uniq!
      symbols.sort!
      expected[state.id] = symbols
    end

    table.state_token_profiles.should eq(expected)
    table.to_tables.state_token_profiles.should eq(expected)

    angle = grammar.find_symbol_by_s_value!("ANGLE").number || raise "Missing ANGLE number"
    rshift = grammar.find_symbol_by_s_value!("RSHIFT").number || raise "Missing RSHIFT number"
    table.state_token_profiles.first.should eq([angle, rshift].sort)
    table.state_token_profiles.any? { |profile| profile == [rshift] }.should be_true
  end
end

describe Lrama::Generator::Crystal do
  it "renders state token profiles and the parser state profile lookup" do
    grammar, _states, table = build_state_profile_tables(state_profile_crg)
    generator = Lrama::Generator::Crystal.new(grammar, table.to_tables, "StateProfileParser")
    rendered = String.build { |io| generator.render(io) }
    rendered.should contain("STATE_TOKEN_PROFILES =")
    rendered.should contain("def state_token_profile(state : Int32) : Lrama::Runtime::TokenProfile")
    rendered.should contain("raise \"Unknown parser state: \#{state}\"")
  end
end
