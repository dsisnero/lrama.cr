require "../../src/lrama"

class RuleValueSubclass < Lrama::Grammar::Rule
end

module RuleValueCases
  def self.symbol(name : String, term = false)
    Lrama::Grammar::Symbol.new(Lrama::Grammar::Symbol::Id.new(name: name, kind: :ident), term: term)
  end

  def self.site
    Lrama::Lexer::Location.new(Lrama::Lexer::GrammarFile.new("rule.y", ""), 1, 0, 1, 0)
  end

  def self.rule
    Lrama::Grammar::Rule.new(lhs: symbol("expr"), rhs: [symbol("NUM", true)], lineno: 3)
  end

  # Enumerate independent fixture mutations; this is not a runtime decision tree.
  # ameba:disable Metrics/CyclomaticComplexity
  def self.equality(name : String) : Bool
    left = rule
    right = left.dup
    case name
    when "copy"
    when "rhs_copy" then right.rhs = left.rhs!.dup
    when "lhs"      then right.lhs = symbol("expr")
    when "lhs_tag"  then right.lhs_tag = Lrama::Lexer::Token::Tag.new("<int>", site)
    when "equal_tags"
      left.lhs_tag = Lrama::Lexer::Token::Tag.new("<int>", site)
      right.lhs_tag = Lrama::Lexer::Token::Tag.new("<int>", site)
    when "rhs" then right.rhs = [symbol("NUM", true)]
    when "rhs_order"
      left.rhs = [symbol("A", true), symbol("B", true)]
      right.rhs = left.rhs!.reverse
    when "code" then right.token_code = Lrama::Lexer::Token::UserCode.new("1", site)
    when "equal_code"
      left.token_code = Lrama::Lexer::Token::UserCode.new("1", site)
      right.token_code = Lrama::Lexer::Token::UserCode.new("1", site)
    when "position"      then right.position_in_original_rule_rhs = 1
    when "nullable"      then right.nullable = false
    when "precedence"    then right.precedence_sym = symbol("PLUS", true)
    when "line"          then right.lineno = 4
    when "id"            then right.id = 99
    when "raw_lhs"       then right._lhs = Lrama::Grammar::Symbol::Id.new(name: "other", kind: :ident)
    when "raw_rhs"       then right._rhs = [Lrama::Grammar::Symbol::Id.new(name: "other", kind: :ident)]
    when "lhs_location"  then right._lhs_location = site
    when "rhs_locations" then right._rhs_locations = [site] of Lrama::Lexer::Location?
    when "original"      then right.original_rule = left
    when "subclass"      then return left == RuleValueSubclass.new(lhs: left.lhs, rhs: left.rhs, lineno: left.lineno)
    when "two_subclasses"
      child = RuleValueSubclass.new(lhs: left.lhs, rhs: left.rhs, lineno: left.lineno)
      return child == child.dup
    when "nil"       then return left == nil
    when "unrelated" then return left == "rule"
    else                  raise "Unknown equality case: #{name}"
    end
    left == right && right == left
  end

  def self.display(name : String)
    value = rule
    num = value.rhs!.first
    num.alias_name = "number"
    num.first_set << num
    case name
    when "empty" then value.rhs!.clear
    when "nonempty"
    when "filtered"
      value.rhs = [symbol("$@1"), num, symbol("$@2")]
    when "all_filtered" then value.rhs = [symbol("$@1")]
    when "action"
      value.token_code = Lrama::Lexer::Token::UserCode.new(" $$ = $1; ", site)
    else raise "Unknown display case: #{name}"
    end
    [value.display_name, value.display_name_without_action, value.as_comment, value.with_actions, value.empty_rule?]
  end
end
