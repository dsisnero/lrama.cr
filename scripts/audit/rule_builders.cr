require "json"
require "../../src/lrama"

private def site(loc : Lrama::Lexer::Location?)
  loc.try { |value| {value.first_line, value.first_column, value.last_line, value.last_column} }
end

private def token(value : Lrama::Lexer::Token::Base?)
  value.try { |entry| {entry.class.name.split("::").last, entry.s_value, site(entry.location)} }
end

private def action(value : Lrama::Grammar::Node::RuleRhs::Action?)
  value.try { |entry| {token(entry.code), entry.alias_name, token(entry.tag), site(entry.location)} }
end

private def node(value : Lrama::Grammar::Node::RuleRhs::Rhs) : JSON::Any
  case value
  when Lrama::Grammar::Node::RuleRhs::Symbol
    JSON.parse({"Symbol", token(value.token), value.alias_name, site(value.location)}.to_json)
  when Lrama::Grammar::Node::RuleRhs::InstantiateRule
    JSON.parse({"InstantiateRule", value.name, value.args.map { |arg| node(arg) }, value.alias_name, token(value.lhs_tag), site(value.location)}.to_json)
  when Lrama::Grammar::Node::RuleRhs::Action
    JSON.parse({"Action", action(value)}.to_json)
  when Lrama::Grammar::Node::RuleRhs::Empty
    JSON.parse({"Empty", site(value.location)}.to_json)
  else
    raise "Unsupported node #{value.class}"
  end
end

private def rule(value : Lrama::Grammar::Rule)
  lhs = value.lhs || raise "Missing LHS"
  {value.id, value._lhs.try(&.name), site(value._lhs_location), value._rhs!.map { |id| {id.name, id.kind.to_s} }, value._rhs_locations.try(&.map { |loc| site(loc) }),
   lhs.number, lhs.name, value.rhs!.map { |sym| {sym.number, sym.name} }, token(value.lhs_tag), token(value.token_code),
   value.position_in_original_rule_rhs, value.nullable, value.precedence_sym.try(&.number), value.lineno, value.original_rule.try(&.id)}
end

private def graph(engine : Lrama::States)
  engine.states.map do |state|
    {state.id, state.kernels.map { |item| {item.rule.id, item.position} }, state.closure.map { |item| {item.rule.id, item.position} },
     state.transitions.map { |transition| {transition.next_sym.number, transition.to_state.id} }, state.reduces.map { |reduce| {reduce.rule.id, reduce.look_ahead.try(&.map(&.number))} }, state.default_reduction_rule.try(&.id)}
  end
end

private def parse(text : String)
  Lrama::GrammarParser.new(Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("builders.y", text))).parse
end

private def builder(value : Lrama::Grammar::RuleBuilder)
  {value.lhs.try(&.name), site(value.lhs_location), value.lhs_alias_name, value.line, token(value.lhs_tag), value.rhs.map { |entry| node(entry) }, action(value.action), value.precedence_sym.try(&.id.name)}
end

private def signature(values : Array(Lrama::Grammar::RuleBuilder))
  values.map { |value| builder(value) }
end

private def edit(grammar : Lrama::Grammar, mode : String)
  original = grammar.rule_builders
  replacement = case mode
                when "reverse", "explicit-start" then original.reverse
                when "select"                    then [original.last]
                when "empty"                     then [] of Lrama::Grammar::RuleBuilder
                else                                  [original.first]
                end
  grammar.rule_builders = replacement
  if mode == "factory"
    donor = original.last
    created = grammar.create_rule_builder(grammar.rule_builders.first.rule_counter, grammar.rule_builders.first.midrule_action_counter)
    created.lhs = original.first.lhs
    created.lhs_location = original.first.lhs_location
    created.lhs_alias_name = original.first.lhs_alias_name
    donor.rhs.each { |entry| created.add_rhs(entry) }
    if donor_action = donor.action
      created.add_rhs(donor_action)
    end
    created.complete_input
    created.line = 42
    created.precedence_sym = grammar.find_symbol_by_s_value!("B")
    replacement.clear
    grammar.add_rule_builder(created)
  end
  {original, replacement}
end

observations = [] of String
grammar = parse("%token A B\n%%\nstart: A | B;\n")
original = grammar.rule_builders
replacement = original.reverse
result = grammar.rule_builders = replacement
observations << {"replace", signature(original), signature(replacement), result.same?(replacement), grammar.rule_builders.same?(replacement), replacement.first.same?(original.last), grammar.rules.empty?}.to_json
replacement.clear
observations << {"clear", signature(original), signature(grammar.rule_builders), grammar.rule_builders.same?(replacement)}.to_json
result = grammar.add_rule_builder(original.last)
observations << {"append", signature(result), result.same?(replacement), result.first.same?(original.last)}.to_json
created = grammar.create_rule_builder(grammar.rule_builders.first.rule_counter, grammar.rule_builders.first.midrule_action_counter)
observations << {"factory-empty", builder(created), created.rule_counter.same?(grammar.rule_builders.first.rule_counter), created.midrule_action_counter.same?(grammar.rule_builders.first.midrule_action_counter), created.parameterized_resolver.same?(grammar.parameterized_resolver), grammar.rule_builders.size}.to_json
prepared = parse("%token A\n%%\nstart: A;\n")
prepared.prepare
held_rules = prepared.rules
held_index = prepared.sym_to_rules
before_rules = held_rules.map { |value| rule(value) }
prepared.rule_builders = [] of Lrama::Grammar::RuleBuilder
observations << {"after-prepare", signature(prepared.rule_builders), prepared.rules.same?(held_rules), prepared.sym_to_rules.same?(held_index), before_rules == prepared.rules.map { |value| rule(value) }}.to_json
JSON.parse(File.read("spec/fixtures/rule_builders/cases.json")).as_a.each do |entry|
  ["lalr", "ielr"].each do |algorithm|
    grammar = parse(entry["grammar"].as_s)
    grammar.define["lr.type"] = algorithm
    cache = grammar.parameterized_resolver.created_lhs_list
    original, replacement = edit(grammar, entry["mode"].as_s)
    before = signature(grammar.rule_builders)
    if entry["mode"].as_s == "empty"
      error = begin
        grammar.prepare
        nil
      rescue ex
        ex.message
      end
      observations << {"empty", algorithm, before, error, grammar.rules.map { |value| rule(value) }, grammar.rule_builders.same?(replacement)}.to_json
      next
    end
    grammar.prepare
    references = grammar.rules.map { |value| value.token_code.try(&.references.map { |ref| {ref.type.to_s, ref.name, ref.number, ref.index, token(ref.ex_tag), ref.first_column, ref.last_column} }) }
    observations << {"prepared", entry["mode"].as_s, algorithm, before, signature(grammar.rule_builders), signature(original), grammar.rule_builders.same?(replacement), grammar.rule_builders.map { |value| replacement.any?(&.same?(value)) }, grammar.rules.map { |value| rule(value) }, references, grammar.sym_to_rules.map { |number, bucket| {number, bucket.map(&.id)} }, cache.same?(grammar.parameterized_resolver.created_lhs_list), cache.map { |id| {id.name, id.kind.to_s} }, grammar.rule_builders.first.rule_counter.increment, grammar.rule_builders.first.midrule_action_counter.increment}.to_json
    engine = Lrama::States.new(grammar)
    engine.compute
    engine.compute_ielr if algorithm == "ielr"
    observations << {"states", entry["mode"].as_s, algorithm, graph(engine)}.to_json
  end
end
if ARGV.includes?("--receipt")
  raise "Native builder contracts changed" unless observations == File.read_lines("spec/fixtures/rule_builders/oracle.jsonl")
  check_id = {% if flag?(:use_logos_lexer) %} "builders-logos" {% else %} "builders-native" {% end %}
  puts({version: 1, tests: [{id: check_id, collected: observations.size, executed: observations.size, passed: observations.size, skipped: 0}]}.to_json)
else
  puts observations.join('\n')
end
