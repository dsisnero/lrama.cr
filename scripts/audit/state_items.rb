require "json"
require_relative "../../lrama/lib/lrama"

JSON.parse(File.read("spec/fixtures/state_items/cases.json")).each do |entry|
  grammar = Lrama::Parser.new(entry["text"], "items.y").parse
  grammar.prepare
  grammar.rules.each do |rule|
    (0..rule.rhs.length).each do |position|
      item = Lrama::State::Item.new(rule: rule, position: position)
      raise "Successor not memoized" unless item.new_by_next_position.equal?(item.new_by_next_position)
      puts({
        "case" => entry["name"], "rule" => item.rule_id, "position" => position, "length" => rule.rhs.length,
        "empty" => item.empty_rule?, "remaining" => item.number_of_rest_symbols,
        "next" => item.next_sym&.name, "next_next" => item.next_next_sym&.name, "previous" => item.previous_sym&.name,
        "end" => item.end_of_rule?, "beginning" => item.beginning_of_rule?, "start" => item.start_item?,
        "before" => item.symbols_before_dot.map(&:name), "after" => item.symbols_after_dot.map(&:name), "transition_tail" => item.symbols_after_transition&.map(&:name),
        "display" => item.display_name, "rest" => item.display_rest, "text" => item.to_s,
        "successor" => item.new_by_next_position.position, "rule_shared" => item.new_by_next_position.rule.equal?(rule),
        "predecessor" => item.predecessor_item_of?(item.new_by_next_position),
      }.to_json)
    end
  end
end

grammar = Lrama::Parser.new("%%\nstart: 'a' | 'b';\n", "items.y").parse
grammar.prepare
other_grammar = Lrama::Parser.new("%%\nstart: 'x';\n", "other.y").parse
other_grammar.prepare
rule = grammar.rules[1]
equal_rule = rule.dup
equal_rule.id = 99
unequal_rule = grammar.rules[2].dup
unequal_rule.id = rule.id
separate_rule = other_grammar.rules.last
separate_rule.id = rule.id
{"same" => rule, "equal-different-id" => equal_rule, "unequal-same-id" => unequal_rule, "separate-grammar" => separate_rule}.each do |relation, other_rule|
  first = Lrama::State::Item.new(rule: rule, position: 0)
  other = Lrama::State::Item.new(rule: other_rule, position: 0)
  puts({"case" => "semantics", "relation" => relation, "equal" => first == other,
        "keys" => {first => 1, other => 2}.size, "predecessor" => first.predecessor_item_of?(other.new_by_next_position)}.to_json)
end
