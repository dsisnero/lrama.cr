require "../../spec/support/diagnostics"

JSON.parse(File.read("spec/fixtures/diagnostics/cases.json")).as_a.each do |entry|
  [false, true].each do |ielr|
    grammar, states = DiagnosticCases.build(entry["source"].as_s)
    states.compute_ielr if ielr
    before = {grammar.parameterized_rules.map(&.to_s), grammar.parameterized_resolver.redefined_rules.map(&.to_s),
              grammar.precedences.map { |prec| {prec.symbol.try(&.name), prec.lineno, prec.used_by?} }}
    [false, true].each do |enabled|
      components = DiagnosticCases.components(grammar, states, enabled)
      output = IO::Memory.new
      logger = DiagnosticCases::Logger.new(output)
      warning = Lrama::Warnings.new(logger, enabled)
      warning.warn(grammar, states)
      messages = logger.messages.dup
      rendered = output.to_s.dup
      warning.warn(grammar, states)
      after = {grammar.parameterized_rules.map(&.to_s), grammar.parameterized_resolver.redefined_rules.map(&.to_s),
               grammar.precedences.map { |prec| {prec.symbol.try(&.name), prec.lineno, prec.used_by?} }}
      puts [entry["name"].as_s, ielr, enabled, before, components, messages, rendered,
            components.flatten == messages, logger.messages == messages + messages, before == after].to_json
    end
  end
end

[false, true].each do |enabled|
  grammar, states = DiagnosticCases.build("%token NUM\n%rule aliased(X): X;\n%%\nstart: NUM;\n")
  grammar.terms.find { |term| term.name == "NUM" }.try(&.alias_name = "aliased")
  logger = DiagnosticCases::Logger.new(IO::Memory.new)
  Lrama::Warnings::NameConflicts.new(logger, enabled).warn(grammar)
  puts ["synthetic-terminal-alias", enabled, logger.messages].to_json
end
