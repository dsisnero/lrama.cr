require "./spec_helper"
require "json"

JSON.parse(File.read(File.join(__DIR__, "fixtures/vendor/inline_nominal_execution.json"))).as_a.each do |entry|
  it "includes #{entry["native_type"].as_s} used only by an inline value in the semantic channel" do
    file = Lrama::Lexer::GrammarFile.new("nominal.y", entry["native"].as_s)
    grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(file)).parse
    grammar.prepare
    grammar.validate!
    grammar.symbols.none? { |symbol| symbol.tag.try(&.member) == entry["native_type"].as_s }.should be_true
    states = Lrama::States.new(grammar)
    states.compute
    output = IO::Memory.new
    Lrama::Generator::Crystal.new(grammar, Lrama::TableBuilder.new(states, grammar).to_tables, "NominalParser").render(output)
    output.to_s.should contain("TypedParser(")
    output.to_s.should contain("| #{entry["native_type"].as_s}")
  end
end
