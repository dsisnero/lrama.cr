require "json"
require "../../src/lrama"

private def site(loc : Lrama::Lexer::Location?)
  loc.try { |value| {value.first_line, value.first_column, value.last_line, value.last_column} }
end

private def token(value : Lrama::Lexer::Token::Base?)
  value.try { |entry| {entry.class.name.split("::").last, entry.s_value, site(entry.location), entry.referred} }
end

private def action(value : Lrama::Grammar::Node::RuleRhs::Action?)
  value.try { |entry| {token(entry.code), entry.alias_name, token(entry.tag), site(entry.location)} }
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
  Lrama::GrammarParser.new(Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("projection.y", text))).parse
end

private alias ProjectionErrors = Array(Tuple(Array(String | Int32?), String, String?))

private def refs(rule : Lrama::Grammar::Rule)
  rule.token_code.try(&.references.map { |ref| {ref.type.to_s, ref.name, ref.number, ref.index, token(ref.ex_tag), ref.first_column, ref.last_column} })
end

private def translate(callable : Proc(String?), errors : ProjectionErrors, key : Array(String | Int32?))
  {"ok", callable.call}
rescue error
  errors << {key, error.class.name, error.message}
  {"error", error.message}
end

private def svg_nodes(svg : String)
  XML.parse(svg).xpath_nodes("//*[local-name()='g'][@class]").compact_map do |item|
    classes = item["class"].split
    kind = classes.includes?("terminal") ? "terminal" : classes.includes?("non-terminal") ? "non-terminal" : nil
    {kind, item.xpath_node(".//*[local-name()='text']").try(&.content)} if kind
  end
end

private def query(grammar : Lrama::Grammar, value : Lrama::Grammar::Rule, errors : ProjectionErrors, key : Array(String | Int32?), render : Bool)
  before = {rule(value), refs(value)}.to_json
  result = translate(-> { value.translated_code(grammar) }, errors, key)
  code = value.token_code
  action = code ? Lrama::Grammar::Code::RuleAction.new(type: :rule_action, token_code: code, rule: value, grammar: grammar) : nil
  delegates = if action && code
                {action.class.name, action.type.to_s, action.s_value, action.line, action.column, action.token_code.same?(code), action.references.same?(code.references), action == Lrama::Grammar::Code::RuleAction.new(type: :rule_action, token_code: code, rule: value, grammar: grammar), action == Lrama::Grammar::Code::RuleAction.new(type: :other, token_code: code, rule: value, grammar: grammar)}
              end
  projected = value.to_diagrams
  JSON.parse({rule(value), refs(value), value.display_name, value.display_name_without_action, value.as_comment, value.with_actions, value.empty_rule?, value.initial_rule?, value.contains_at_reference?, result, delegates, projected.to_s, projected.child_nodes.map(&.to_s), render ? svg_nodes(projected.render) : nil, before == {rule(value), refs(value)}.to_json}.to_json)
end

observations = [] of String
errors = [] of Tuple(Array(String | Int32?), String, String?)
backends = [] of String
JSON.parse(File.read("spec/fixtures/rule_code_projections/cases.json")).as_a.each do |entry|
  grammar = parse(entry["grammar"].as_s)
  grammar.prepare
  name = entry["name"].as_s
  render = entry["svg"]?.try(&.as_bool) || false
  observations << {"rules", name, "prepared", grammar.rules.map { |value| query(grammar, value, errors, [name, "prepared", value.id] of String | Int32?, render) }}.to_json
  if render
    grammar.rules.each do |value|
      projection = value.to_diagrams
      backends << {name, value.id, projection.class.name, projection.child_nodes.map(&.class.name), projection.to_s, projection.render}.to_json
    end
  end
  ["lalr", "ielr"].each do |algorithm|
    engine = Lrama::States.new(grammar)
    engine.compute
    engine.compute_ielr if algorithm == "ielr"
    observations << {"states", name, algorithm, graph(engine)}.to_json
    observations << {"rules", name, algorithm, grammar.rules.map { |value| query(grammar, value, errors, [name, algorithm, value.id] of String | Int32?, render) }}.to_json
  end
end
context = parse("%union { int value; }\n%token NUM\n%%\nstart: NUM { $1; };\n")
context.prepare
value = context.rules.last
code = Lrama::Grammar::Code::RuleAction.new(type: :rule_action, token_code: value.token_code || raise("Missing action"), rule: value, grammar: context)
observations << {"context", "union", translate(-> { code.translated_code.as(String?) }, errors, ["context", "union"] of String | Int32?)}.to_json
context.union = nil
observations << {"context", "removed", translate(-> { code.translated_code.as(String?) }, errors, ["context", "removed"] of String | Int32?)}.to_json
value = context.rules.last
projection = value.to_diagrams
original = value.rhs
value.rhs = [] of Lrama::Grammar::Symbol
observations << {"diagram-replacement", projection.to_s, projection.child_nodes.map(&.to_s), value.to_diagrams.to_s}.to_json
value.rhs = original

private class RuleProjectionOverride < Lrama::Grammar::Rule
  def to_diagrams : Lrama::Diagram::Railroad::Sequence
    Lrama::Diagram::Railroad::Sequence.new([Lrama::Diagram::Railroad::Terminal.new("CUSTOM")] of Lrama::Diagram::Railroad::Node)
  end
end

lhs = Lrama::Grammar::Symbol.new(id: Lrama::Grammar::Symbol::Id.new(name: "start", kind: :ident), term: false)
rhs = Lrama::Grammar::Symbol.new(id: Lrama::Grammar::Symbol::Id.new(name: "NUM", kind: :ident), term: true)
value = RuleProjectionOverride.new(lhs: lhs, rhs: [rhs])
view = Lrama::Grammar.new
view.rules = [value] of Lrama::Grammar::Rule
original = value.rhs
sections = Lrama::Diagram.new(io: IO::Memory.new, grammar: view).linked_sections.map { |section| {section[:name], section[:id], svg_nodes(section[:svg]), section[:referenced_by]} }
observations << {"diagram-override", sections, value.display_name, value.rhs!.map(&.name), value.rhs.same?(original)}.to_json
if ARGV.includes?("--exceptions")
  puts errors.map(&.to_json).join('\n')
elsif ARGV.includes?("--backend")
  puts backends.join('\n')
elsif ARGV.includes?("--receipt")
  raise "Native rule projections changed" unless observations == File.read_lines("spec/fixtures/rule_code_projections/oracle.jsonl")
  raise "Native exception boundary changed" unless errors.map(&.to_json) == File.read_lines("spec/fixtures/rule_code_projections/native-exceptions.jsonl")
  raise "Native renderer boundary changed" unless backends == File.read_lines("spec/fixtures/rule_code_projections/native-backend.jsonl")
  check_id = {% if flag?(:use_logos_lexer) %} "rule-projection-logos" {% else %} "rule-projection-native" {% end %}
  puts({version: 1, tests: [{id: check_id, collected: observations.size, executed: observations.size, passed: observations.size, skipped: 0}]}.to_json)
else
  puts observations.join('\n')
end
