require "../../spec/support/table_actions"

JSON.parse(File.read(ARGV[0]? || "spec/fixtures/vendor/tables/cases.json")).as_a.each do |entry|
  ["lalr", "ielr"].each do |mode|
    [false, true].each do |keep|
      [false, true].each do |shuffled|
        grammar, states, table = TableActions.build(entry, mode, shuffled, keep_unreachable: keep)
        puts({name: entry["name"].as_s, mode: mode, keep: keep, shuffled: shuffled,
              count: states.states.size,
              actions: states.states.map { |state| grammar.terms.map { |term| TableActions.action(table, state.id, term.number || raise "Missing terminal number") } },
              gotos: states.states.map { |state| states.nterms.map_with_index { |_, index| TableActions.goto_state(table, state.id, index) } },
              metadata: {yyrbase: table.yyrbase, yyrgoto: table.yyrgoto, yydlen: table.yydlen, yydbase: table.yydbase, yydgoto: table.yydgoto, yyunit: table.yyunit},
              raw: {table.yypact, table.yypgoto, table.yydefact, table.yydefgoto, table.yytable, table.yycheck,
                    table.yyr1, table.yyr2, table.yylast, table.yypact_ninf, table.yytable_ninf, table.yyfinal}}.to_json)
      end
    end
  end
end
