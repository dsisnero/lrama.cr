require "json"
require "../../src/lrama"

JSON.parse(File.read("spec/fixtures/vendor/analysis/report_cases.json")).as_a.each do |entry|
  [false, true].each do |keep|
    source = (keep ? "%define lr.keep-unreachable-state true\n" : "") + entry["source"].as_s
    file = Lrama::Lexer::GrammarFile.new("analysis.y", source)
    grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(file)).parse
    grammar.prepare
    grammar.validate!
    states = Lrama::States.new(grammar)
    states.compute
    states.compute_ielr
    output = IO::Memory.new
    Lrama::Reporter::Ielr.new(ielr: true).report(output, states)
    lookbacks = states.lookback_relation.map do |id, rules|
      {id, rules.map do |rule, gotos|
        {rule, gotos.map { |goto| {goto.from_state.id, goto.next_sym.number || raise("Missing symbol number"), goto.to_state.id} }.sort}
      end.sort_by(&.first)}
    end.sort_by(&.first)
    lookaheads = states.la.map do |id, rules|
      {id, rules.map { |rule, terms| {rule, terms.map { |term| term.number || raise "Missing terminal number" }.sort} }.sort_by(&.first)}
    end.sort_by(&.first)
    puts({name: entry["name"].as_s, keep: keep, count: states.states.size,
          creation_ids: states.states_in_creation_order.map(&.id), report: output.to_s,
          lookbacks: lookbacks, lookaheads: lookaheads}.to_json)
  end
end
