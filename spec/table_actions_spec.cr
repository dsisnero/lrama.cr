require "./spec_helper"
require "./support/table_actions"

TableActions::CASES.each do |entry|
  ["lalr", "ielr"].each do |mode|
    [false, true].each do |shuffled|
      it "selects #{entry["name"].as_s} actions for #{mode} with shuffled reductions=#{shuffled}" do
        grammar, states, table = TableActions.build(entry, mode, shuffled)
        case entry["name"].as_s
        when "selected"
          state = states.states.find { |item| item.reduces.size == 2 } || raise "Missing reduction state"
          empty = state.reduces.find(&.rule.empty_rule?) || raise "Missing empty reduction"
          direct = state.reduces.find { |reduce| !reduce.rule.empty_rule? } || raise "Missing direct reduction"
          token = grammar.find_symbol_by_s_value!("'b'")
          (empty.look_ahead || raise "Missing lookahead").should contain(token)
          empty.selected_look_ahead.should_not contain(token)
          TableActions.action(table, state.id, token.number || raise "Missing number").should eq(-((direct.rule.id || raise "Missing ID") + 1))
        when "rr-empty-first", "rr-direct-first"
          state = states.states.find { |item| item.reduces.size == 2 } || raise "Missing reduction state"
          token = grammar.find_symbol_by_s_value!("'b'")
          TableActions.action(table, state.id, token.number || raise "Missing number").should eq(-((grammar.rules[3].id || raise "Missing ID") + 1))
        when "duplicate-empty", "duplicate-terminal"
          state = states.states.find { |item| item.reduces.size == 2 } || raise "Missing reduction state"
          TableActions.action(table, state.id, grammar.eof_symbol!.number || raise "Missing EOF").should eq(-((grammar.rules[-2].id || raise "Missing ID") + 1))
        when "default"
          table.yydefact.any? { |rule| rule > 0 }.should be_true
        when "nonassoc"
          states.states.flat_map(&.resolved_conflicts).any? { |conflict| conflict.which == :error }.should be_true
        when "shift"
          states.sr_conflicts_count.should be > 0
        end
        entry["inputs"].as_a.each do |input|
          TableActions.accepts?(grammar, table, input[0].as_s).should eq(input[1].as_bool)
        end
      end
    end
  end
end
