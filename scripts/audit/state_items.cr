require "../../spec/support/conflict_counts"

JSON.parse(File.read("spec/fixtures/state_items/cases.json")).as_a.each do |entry|
  grammar, _ = ConflictCountCases.build(entry["text"].as_s)
  grammar.rules.each do |rule|
    (0..rule.rhs!.size).each do |position|
      item = Lrama::State::Item.new(rule, position)
      puts({
        "case" => entry["name"].as_s, "rule" => item.rule_id, "position" => position, "length" => rule.rhs!.size,
        "empty" => item.empty_rule?, "remaining" => item.number_of_rest_symbols,
        "next" => item.next_sym.try(&.name), "next_next" => item.next_next_sym.try(&.name), "previous" => item.previous_sym.try(&.name),
        "end" => item.end_of_rule?, "beginning" => item.beginning_of_rule?, "start" => item.start_item?,
        "before" => item.symbols_before_dot.map(&.name), "after" => item.symbols_after_dot.map(&.name), "transition_tail" => item.symbols_after_transition.map(&.name),
        "display" => item.display_name, "rest" => item.display_rest, "text" => item.to_s,
        "successor" => item.new_by_next_position.position, "rule_shared" => item.new_by_next_position.rule.same?(rule),
        "predecessor" => item.predecessor_item_of?(item.new_by_next_position),
      }.to_json)
    end
  end
end

grammar, _ = ConflictCountCases.build("%%\nstart: 'a' | 'b';\n")
other_grammar, _ = ConflictCountCases.build("%%\nstart: 'x';\n")
rule = grammar.rules[1]
equal_rule = rule.dup
equal_rule.id = 99
unequal_rule = grammar.rules[2].dup
unequal_rule.id = rule.id
separate_rule = other_grammar.rules.last
separate_rule.id = rule.id
{"same" => rule, "equal-different-id" => equal_rule, "unequal-same-id" => unequal_rule, "separate-grammar" => separate_rule}.each do |relation, other_rule|
  first = Lrama::State::Item.new(rule, 0)
  other = Lrama::State::Item.new(other_rule, 0)
  puts({"case" => "semantics", "relation" => relation, "equal" => first == other,
        "keys" => {first => 1, other => 2}.size, "predecessor" => first.predecessor_item_of?(other.new_by_next_position)}.to_json)
end
