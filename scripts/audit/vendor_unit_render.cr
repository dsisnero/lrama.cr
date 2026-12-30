require "json"
require "../../src/lrama"

paths = %w[inline_execution inline_saved_execution inline_locations_execution inline_shared_locations_execution parameterized_binding_execution instance_identity_execution inline_forwarding_execution default_conversion_execution inline_nominal_execution stdlib_execution inline_index_execution]
count = 0
paths.each do |path|
  JSON.parse(File.read("spec/fixtures/vendor/#{path}.json")).as_a.each do |entry|
    file = Lrama::Lexer::GrammarFile.new("unit-render.y", entry["native"].as_s)
    grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(file)).parse
    Lrama::Stdlib.merge_into(grammar)
    grammar.prepare
    grammar.validate!
    ["lalr", "ielr"].each do |mode|
      grammar.define["lr.type"] = mode
      states = Lrama::States.new(grammar)
      states.compute
      states.compute_ielr if mode == "ielr"
      outputs = ["false", "true"].map do |value|
        grammar.define["lr.eliminate-unit-rules"] = value
        output = IO::Memory.new
        Lrama::Generator::Crystal.new(grammar, Lrama::TableBuilder.new(states, grammar).to_tables, "UnitRenderParser", error_recovery: entry["recovery"]?.try(&.as_bool) || false).render(output)
        output.to_s
      end
      raise "Native unit export changed #{path}/#{entry["name"]}/#{mode}" unless outputs[0] == outputs[1]
      count += 1
    end
  end
end
puts "#{count} complete native renders are identical with unit elimination requested or disabled."
