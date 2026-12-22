require "json"
require "../../src/lrama"

private def parse(text : String, locations = false)
  Lrama::GrammarParser.new(Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("flags.y", text)), locations).parse
end

private def flags(grammar : Lrama::Grammar)
  {grammar.locations, grammar.required, grammar.no_stdlib}
end

private def required_warning(grammar : Lrama::Grammar, enabled : Bool)
  io = IO::Memory.new
  Lrama::Warnings::Required.new(Lrama::Logger.new(io), enabled).warn(grammar)
  io.to_s
end

private def refs(grammar : Lrama::Grammar)
  grammar.rules.map do |rule|
    values = rule.token_code.try(&.references.map { |ref| {ref.type.to_s, ref.name, ref.number, ref.index, ref.ex_tag.try(&.s_value), ref.first_column, ref.last_column} })
    {rule._lhs.try(&.name), rule.contains_at_reference?, values}
  end
end

observations = [] of String
[false, true].each do |locations|
  [false, true].each do |required|
    [false, true].each do |no_stdlib|
      grammar = parse("%%\nstart: %empty;\n")
      result = {(grammar.locations = locations), (grammar.required = required), (grammar.no_stdlib = no_stdlib)}
      observations << {"assign", result, flags(grammar), required_warning(grammar, false), required_warning(grammar, true)}.to_json
    end
  end
end
JSON.parse(File.read("spec/fixtures/feature_flags/cases.json")).as_a.each do |entry|
  grammar = parse(entry["source"].as_s, entry["locations"].as_bool)
  before = flags(grammar)
  if values = entry["override"].as_a?
    grammar.locations = values[0].as_bool
    grammar.required = values[1].as_bool
    grammar.no_stdlib = values[2].as_bool
  end
  edited = flags(grammar)
  grammar.prepare
  prepared = flags(grammar)
  rule_refs = refs(grammar)
  grammar.locations = false
  inferred = grammar.set_locations
  observations << {"prepared", entry["name"].as_s, before, edited, prepared, rule_refs, inferred, flags(grammar), required_warning(grammar, true)}.to_json
end
[false, true].each do |no_stdlib|
  grammar = parse("%token A\n%%\nstart: option(A);\n")
  grammar.no_stdlib = no_stdlib
  Lrama::Stdlib.merge_into(grammar)
  library = grammar.parameterized_rules.map { |rule| {rule.name, rule.required_parameters_count, rule.inline?} }
  outcome = begin
    grammar.prepare
    {"ok", grammar.rules.map { |rule| {rule._lhs.try(&.name), rule._rhs!.map(&.name)} }}
  rescue error
    {"error", error.message}
  end
  observations << {"library", no_stdlib, flags(grammar), library, outcome}.to_json
end

private class FlagAuditOverride < Lrama::Grammar
  def locations? : Bool
    true
  end

  def required? : Bool
    true
  end

  def no_stdlib? : Bool
    true
  end
end

custom = FlagAuditOverride.new
warning = required_warning(custom, true)
Lrama::Stdlib.merge_into(custom)
observations << {"predicate-overrides", flags(custom), warning, custom.parameterized_rules.map { |rule| {rule.name, rule.required_parameters_count, rule.inline?} }}.to_json
if ARGV.includes?("--receipt")
  raise "Native feature flags changed" unless observations == File.read_lines("spec/fixtures/feature_flags/oracle.jsonl")
  puts({version: 1, tests: [{id: "flags-native", collected: observations.size, executed: observations.size, passed: observations.size, skipped: 0}]}.to_json)
else
  observations.each { |observation| puts observation }
end
