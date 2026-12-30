require "../../spec/support/table_actions"

def unit_raw(table)
  {table.yypact, table.yypgoto, table.yydefact, table.yydefgoto, table.yytable, table.yycheck,
   table.yyr1, table.yyr2, table.yylast, table.yypact_ninf, table.yytable_ninf, table.yyfinal}
end

cases = JSON.parse(File.read("spec/fixtures/vendor/tables/cases.json")).as_a
cases << JSON.parse({name: "metadata", text: File.read("spec/fixtures/vendor/tables/metadata.y")}.to_json)
cases.each do |entry|
  ["lalr", "ielr"].each do |mode|
    [false, true].each do |keep|
      [false, true].each do |shuffled|
        [false, true].each do |unit|
          [false, true].each do |preserve|
            text = entry["text"].as_s.sub("%%", "%define lr.keep-unreachable-state #{keep}\n%define lr.eliminate-unit-rules #{unit}\n%%")
            grammar, states = ConflictCountCases.build(text, mode)
            states.states.each(&.reduces.reverse!) if shuffled
            table = Lrama::TableBuilder.new(states, grammar, preserve_unit_rules: preserve)
            puts({name: entry["name"].as_s, mode: mode, keep: keep, shuffled: shuffled, unit: unit, preserve: preserve,
                  raw: unit_raw(table), metadata: {table.yyrbase, table.yyrgoto, table.yydlen, table.yydbase, table.yydgoto, table.yyunit},
                  runtime_raw: unit_raw(table.to_tables)}.to_json)
          end
        end
      end
    end
  end
end
