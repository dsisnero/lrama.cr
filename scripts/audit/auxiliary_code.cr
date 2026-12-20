require "json"
require "../../src/lrama"

private def parse(text : String)
  Lrama::GrammarParser.new(Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("aux.y", text))).parse
end

private def snapshot(aux : Lrama::Grammar::Auxiliary)
  {aux.prologue, aux.epilogue, aux.prologue_first_lineno, aux.epilogue_first_lineno}
end

fixtures = JSON.parse(File.read("spec/fixtures/auxiliary_code/cases.json"))
observations = [] of String
fixtures["grammars"].as_a.each do |entry|
  grammar = parse(entry["source"].as_s)
  aux = grammar.aux
  before = snapshot(aux)
  grammar.prepare
  observations << {"parsed", entry["name"].as_s, before, snapshot(grammar.aux), grammar.aux.same?(aux)}.to_json
end
aux = Lrama::Grammar::Auxiliary.new
observations << {"default", snapshot(aux)}.to_json
fixtures["values"].as_a.each do |entry|
  prologue, epilogue, first, last = entry[0].as_s?, entry[1].as_s?, entry[2].as_i?, entry[3].as_i?
  result = {(aux.prologue = prologue), (aux.epilogue = epilogue), (aux.prologue_first_lineno = first), (aux.epilogue_first_lineno = last)}
  observations << {"aux-setters", result, snapshot(aux)}.to_json
end
grammar = parse(fixtures["grammars"][1]["source"].as_s)
aux = grammar.aux
fixtures["values"].as_a.each do |entry|
  prologue, epilogue, first, last = entry[0].as_s?, entry[1].as_s?, entry[2].as_i?, entry[3].as_i?
  result = {(grammar.prologue = prologue), (grammar.epilogue = epilogue), (grammar.prologue_first_lineno = first), (grammar.epilogue_first_lineno = last)}
  observations << {"root-writers", result, snapshot(grammar.aux), grammar.aux.same?(aux)}.to_json
end
# Observe inserted snippets without equating the complete C and Crystal programs.
grammar = parse("%{OLD_PROLOGUE_MARKER%}\n%%\nstart: %empty;\n%%OLD_EPILOGUE_MARKER")
grammar.prepare
states = Lrama::States.new(grammar)
states.compute
generator = Lrama::Generator::Crystal.new(grammar, Lrama::TableBuilder.new(states, grammar).to_tables)
[{"NEW_PROLOGUE_MARKER\né中", "NEW_EPILOGUE_MARKER\nline"}, {nil, nil}, {"", ""}, {"FINAL_PROLOGUE_MARKER", "FINAL_EPILOGUE_MARKER"}].each do |prologue, epilogue|
  grammar.aux.prologue = prologue
  grammar.aux.epilogue = epilogue
  rendered = String.build { |io| generator.render(io) }
  values = ["OLD_PROLOGUE_MARKER", "OLD_EPILOGUE_MARKER", "NEW_PROLOGUE_MARKER", "NEW_EPILOGUE_MARKER", "FINAL_PROLOGUE_MARKER", "FINAL_EPILOGUE_MARKER"]
  hits = values.map { |text| {text, rendered.scan(text).size} }
  ordered = if prologue && epilogue && !prologue.empty? && !epilogue.empty?
              rendered.index!(prologue) < rendered.index!(epilogue)
            end
  observations << {"output", snapshot(grammar.aux), hits, ordered}.to_json
end

private class AuxiliaryAuditOverride < Lrama::Grammar
  @public_view = Lrama::Grammar::Auxiliary.new

  def aux : Lrama::Grammar::Auxiliary
    @public_view
  end

  def stored_aux : Lrama::Grammar::Auxiliary
    @aux
  end
end

custom = AuxiliaryAuditOverride.new
returns = {(custom.prologue = "private prologue"), (custom.epilogue = "private epilogue"), (custom.prologue_first_lineno = 2), (custom.epilogue_first_lineno = 3)}
observations << {"overridden-reader", returns, snapshot(custom.stored_aux), snapshot(custom.aux)}.to_json
if ARGV.includes?("--receipt")
  raise "Native auxiliary contracts changed" unless observations == File.read_lines("spec/fixtures/auxiliary_code/oracle.jsonl")
  puts({version: 1, tests: [{id: "auxiliary-native", collected: observations.size, executed: observations.size, passed: observations.size, skipped: 0}]}.to_json)
else
  observations.each { |observation| puts observation }
end
