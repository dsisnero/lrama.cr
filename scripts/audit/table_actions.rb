require "json"
require_relative "../../lrama/lib/lrama"

module TableActions
  def self.action(table, state, token)
    base = table.yypact[state]
    index = base + token
    if base != table.yypact_ninf && index >= 0 && index <= table.yylast && table.yycheck[index] == token
      value = table.yytable[index]
      return value == table.yytable_ninf ? 0 : value
    end
    -table.yydefact[state]
  end
  def self.goto_state(table, state, sequence)
    index = table.yypgoto[sequence] + state
    if index >= 0 && index <= table.yylast && table.yycheck[index] == state
      table.yytable[index]
    else
      table.yydefgoto[sequence]
    end
  end
  def self.accepts?(grammar, table, text)
    numbers = text.chars.map { |character| (grammar.terms.find { |term| term.name == "'#{character}'" } || grammar.undef_symbol).number }
    numbers << grammar.eof_symbol.number
    stack = [0]
    offset = 0
    10_000.times do
      return true if stack.last == table.yyfinal
      token = numbers[offset] || numbers.last
      value = action(table, stack.last, token)
      return false if value == 0
      if value > 0
        stack << value
        offset += 1
      else
        rule = -value
        table.yyr2[rule].times { stack.pop }
        stack << goto_state(table, stack.last, table.yyr1[rule] - table.yyntokens)
      end
    end
    raise "Table simulation exceeded step bound"
  end
end

JSON.parse(File.read("spec/fixtures/table_actions/cases.json")).each do |entry|
  ["lalr", "ielr"].each do |mode|
    [false, true].each do |shuffled|
      grammar = Lrama::Parser.new("%define lr.type #{mode}\n#{entry['text']}", "table_actions.y").parse
      # Match the native probe's explicit old-pin full-graph policy.
      grammar.define["lr.keep-unreachable-state"] = "true"
      grammar.prepare
      grammar.validate!
      states = Lrama::States.new(grammar, Lrama::Tracer.new(Lrama::Logger.new))
      states.compute
      states.compute_ielr if mode == "ielr"
      states.states.each { |state| state.reduces = state.reduces.reverse } if shuffled
      table = Lrama::Context.new(states)
      inputs = entry["inputs"].map do |text, expected|
        actual = TableActions.accepts?(grammar, table, text)
        raise "Unexpected source outcome for #{entry['name']}/#{mode}/#{text}" unless actual == expected
        [text, actual]
      end
      puts [entry["name"], mode, shuffled,
            states.states.map { |state| [state.id, grammar.terms.map { |term| TableActions.action(table, state.id, term.number) }] },
            states.states.map { |state| [state.id, states.nterms.each_index.map { |sequence| TableActions.goto_state(table, state.id, sequence) }] },
            [table.yypact, table.yypgoto, table.yydefact, table.yydefgoto, table.yytable, table.yycheck, table.yyr1, table.yyr2, table.yylast, table.yypact_ninf, table.yytable_ninf, table.yyfinal],
            states.states.map { |state| [state.id, state.reduces.map { |reduce| [reduce.rule.id, reduce.look_ahead&.map(&:number), reduce.selected_look_ahead.map(&:number)] }] }, inputs].to_json
    end
  end
end
