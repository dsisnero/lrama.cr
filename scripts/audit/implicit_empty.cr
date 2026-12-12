require "../../spec/support/implicit_empty"

JSON.parse(File.read("spec/fixtures/implicit_empty/cases.json")).as_a.each do |entry|
  [false, true].each do |prepared|
    grammar = ImplicitEmptyCases.parse(entry["source"].as_s)
    states = prepared ? ImplicitEmptyCases.prepare(grammar) : nil
    before = ImplicitEmptyCases.snapshot(grammar)
    rules = grammar.rules.map { |rule| {rule.id, rule.as_comment, rule.original_rule.try(&.id)} }
    [false, true].each do |enabled|
      output = IO::Memory.new
      logger = ImplicitEmptyCases::Logger.new(output)
      warning = Lrama::Warnings::ImplicitEmpty.new(logger, enabled)
      warning.warn(grammar)
      messages = logger.messages.dup
      rendered = output.to_s.dup
      warning.warn(grammar)
      dispatch_output = IO::Memory.new
      dispatch = ImplicitEmptyCases::Logger.new(dispatch_output)
      Lrama::Warnings.new(dispatch, enabled).warn(grammar, states) if states
      puts [entry["name"].as_s, prepared, enabled, before, rules, messages, rendered,
            logger.messages == messages + messages, ImplicitEmptyCases.snapshot(grammar) == before,
            dispatch.messages, dispatch_output.to_s].to_json
    end
  end
end
