require "json"
require_relative "../../lrama/lib/lrama"

class RuleValueSubclass < Lrama::Grammar::Rule
end

module RuleValueCases
  def self.symbol(name, term = false)
    value = Lrama::Grammar::Symbol.new(id: Lrama::Grammar::Symbol::Id.new(name: name, kind: :ident), term: term)
    value.first_set = Set.new
    value
  end

  def self.site
    Lrama::Lexer::Location.new(grammar_file: Lrama::Lexer::GrammarFile.new("rule.y", ""), first_line: 1, first_column: 0, last_line: 1, last_column: 0)
  end

  def self.rule
    Lrama::Grammar::Rule.new(lhs: symbol("expr"), rhs: [symbol("NUM", true)], _rhs: [], lineno: 3)
  end

  def self.equality(name)
    left = rule
    right = left.dup
    case name
    when "copy"
    when "rhs_copy" then right.rhs = left.rhs.dup
    when "lhs" then right.lhs = symbol("expr")
    when "lhs_tag" then right.lhs_tag = Lrama::Lexer::Token::Tag.new(s_value: "<int>", location: site)
    when "equal_tags"
      left.lhs_tag = Lrama::Lexer::Token::Tag.new(s_value: "<int>", location: site)
      right.lhs_tag = Lrama::Lexer::Token::Tag.new(s_value: "<int>", location: site)
    when "rhs" then right.rhs = [symbol("NUM", true)]
    when "rhs_order"
      left.rhs = [symbol("A", true), symbol("B", true)]
      right.rhs = left.rhs.reverse
    when "code" then right.token_code = Lrama::Lexer::Token::UserCode.new(s_value: "1", location: site)
    when "equal_code"
      left.token_code = Lrama::Lexer::Token::UserCode.new(s_value: "1", location: site)
      right.token_code = Lrama::Lexer::Token::UserCode.new(s_value: "1", location: site)
    when "position" then right.position_in_original_rule_rhs = 1
    when "nullable" then right.nullable = false
    when "precedence" then right.precedence_sym = symbol("PLUS", true)
    when "line" then right.lineno = 4
    when "id" then right.id = 99
    when "raw_lhs" then right._lhs = Lrama::Grammar::Symbol::Id.new(name: "other", kind: :ident)
    when "raw_rhs" then right._rhs = [Lrama::Grammar::Symbol::Id.new(name: "other", kind: :ident)]
    when "lhs_location" then right._lhs_location = site
    when "rhs_locations" then right._rhs_locations = [site]
    when "original" then right.original_rule = left
    when "subclass" then return left == RuleValueSubclass.new(lhs: left.lhs, rhs: left.rhs, lineno: left.lineno)
    when "two_subclasses"
      child = RuleValueSubclass.new(lhs: left.lhs, rhs: left.rhs, lineno: left.lineno)
      return child == child.dup
    when "nil" then return left == nil
    when "unrelated" then return left == "rule"
    else raise "Unknown equality case: #{name}"
    end
    left == right && right == left
  end

  def self.display(name)
    value = rule
    num = value.rhs.first
    num.alias_name = "number"
    num.first_set << num
    case name
    when "empty" then value.rhs.clear
    when "nonempty"
    when "filtered" then value.rhs = [symbol("$@1"), num, symbol("$@2")]
    when "all_filtered" then value.rhs = [symbol("$@1")]
    when "action" then value.token_code = Lrama::Lexer::Token::UserCode.new(s_value: " $$ = $1; ", location: site)
    else raise "Unknown display case: #{name}"
    end
    [value.display_name, value.display_name_without_action, value.as_comment, value.with_actions, value.empty_rule?]
  end
end

fixture = JSON.parse(File.read("spec/fixtures/rule_values/cases.json"))
fixture["equality"].each { |entry| puts ["equal", entry["name"], RuleValueCases.equality(entry["name"])].to_json }
fixture["display"].each { |entry| puts ["display", entry["name"], RuleValueCases.display(entry["name"])].to_json }
# Ruby keeps eql?/Hash identity independently of its semantic == overload.
left = RuleValueCases.rule
right = left.dup
raise "Source Hash contract changed" unless left == right && !left.eql?(right) && {left => 1, right => 2}.size == 2
raise "Source default arrays changed" unless Lrama::Grammar::Rule.new.rhs.nil? && Lrama::Grammar::Rule.new._rhs.nil?

texts = ["%%\nexpr: ;\n%%\n", "%token NUM\n%%\nexpr: NUM;\n%%\n", "%token NUM\n%%\nexpr: %empty | NUM { 1; } NUM;\n%%\n"]
texts.each_with_index do |text, index|
  grammar = Lrama::Parser.new(text, "rule.y").parse
  grammar.prepare
  puts ["parsed", index, grammar.rules.map { |value| [value.display_name, value.display_name_without_action, value.as_comment, value.with_actions] }].to_json
  [{rules: true}, {only_explicit: true}, {actions: true}].each do |options|
    output = StringIO.new
    Lrama::Tracer.new(output, **options).trace(grammar)
    label = options.keys.first.to_s.sub("only_explicit", "only_explicit_rules")
    puts ["trace", index, label, output.string].to_json
  end
end
bad = Lrama::Grammar.new(Lrama::Grammar::Counter.new(0), Lrama::Grammar::Counter.new(0), false)
bad.rules << Lrama::Grammar::Rule.new(lhs: RuleValueCases.symbol("PLUS", true), rhs: [], lineno: 15)
message = nil
begin
  bad.validate!
rescue => error
  message = error.message
end
raise "Expected invalid terminal LHS" unless message
puts ["diagnostic", message].to_json
