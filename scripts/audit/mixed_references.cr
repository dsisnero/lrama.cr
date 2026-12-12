require "../../spec/support/mixed_references"

def snapshot(grammar)
  grammar.rules.map do |rule|
    code = rule.token_code
    {rule.id, rule.as_comment, rule.original_rule.try(&.id), code.try(&.s_value),
     code.try(&.references.map do |ref|
       {ref.type.to_s, ref.name, ref.number, ref.index, ref.ex_tag.try(&.s_value),
        ref.first_column, ref.last_column}
     end)}
  end
end

JSON.parse(File.read("spec/fixtures/mixed_references/cases.json")).as_a.each do |entry|
  grammar, states = MixedReferenceCases.build(entry["source"].as_s)
  before = snapshot(grammar)
  [false, true].each do |enabled|
    output = IO::Memory.new
    logger = MixedReferenceCases::Logger.new(output)
    warning = Lrama::Warnings::MixedReferences.new(logger, enabled)
    warning.warn(grammar)
    messages = logger.messages.dup
    rendered = output.to_s.dup
    warning.warn(grammar)
    dispatch_output = IO::Memory.new
    dispatch = MixedReferenceCases::Logger.new(dispatch_output)
    Lrama::Warnings.new(dispatch, enabled).warn(grammar, states)
    puts [entry["name"].as_s, enabled, messages, rendered, before,
          logger.messages == messages + messages, snapshot(grammar) == before,
          dispatch.messages, dispatch_output.to_s].to_json
  end
end

grammar, _ = MixedReferenceCases.build("%token NUM\n%%\nexpr: NUM[left] { $1; $left; };\n")
template = grammar.rules.last
first = Lrama::Grammar::Rule.new(lhs: template.lhs, rhs: template.rhs, token_code: template.token_code)
second = Lrama::Grammar::Rule.new(lhs: template.lhs, rhs: template.rhs, token_code: template.token_code)
grammar.rules.clear
grammar.rules.concat([first, second])
output = IO::Memory.new
logger = MixedReferenceCases::Logger.new(output)
Lrama::Warnings::MixedReferences.new(logger, true).warn(grammar)
puts ["equal-distinct-rules", first == second, first.same?(second), logger.messages, output.to_s].to_json

grammar, _ = MixedReferenceCases.build("%token NUM\n%%\nexpr: NUM[left] { $1; } | NUM[right] NUM { $right; };\n")
first_action, second_action = grammar.rules.select(&.token_code)
first_original = Lrama::Grammar::Rule.new(lhs: first_action.lhs, rhs: first_action.rhs)
second_original = Lrama::Grammar::Rule.new(lhs: first_action.lhs, rhs: first_action.rhs)
first_action.original_rule = first_original
[second_original, first_original].each_with_index do |original, index|
  second_action.original_rule = original
  output = IO::Memory.new
  logger = MixedReferenceCases::Logger.new(output)
  Lrama::Warnings::MixedReferences.new(logger, true).warn(grammar)
  puts ["original-rule-identity", index, first_original == second_original, logger.messages, output.to_s].to_json
end
