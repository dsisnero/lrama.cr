require "./table_actions"

module VendorContextObservation
  def self.raw(table)
    {table.yypact, table.yypgoto, table.yydefact, table.yydefgoto, table.yytable, table.yycheck,
     table.yyr1, table.yyr2, table.yylast, table.yypact_ninf, table.yytable_ninf, table.yyfinal}
  end

  def self.matrices(table, states)
    actions = states.states.map do |state|
      states.terms.map do |term|
        number = term.number || raise "Missing terminal number"
        base = table.yypact[state.id]
        index = base + number
        if base != table.yypact_ninf && index >= 0 && index <= table.yylast && table.yycheck[index] == number
          value = table.yytable[index]
          value == table.yytable_ninf ? 0 : value
        else
          -table.yydefact[state.id]
        end
      end
    end
    gotos = states.states.map do |state|
      states.nterms.map_with_index do |_, index|
        offset = table.yypgoto[index] + state.id
        offset >= 0 && offset <= table.yylast && table.yycheck[offset] == state.id ? table.yytable[offset] : table.yydefgoto[index]
      end
    end
    {actions, gotos}
  end

  def self.observe(entry, mode, keep, shuffled, unit, preserve) : JSON::Any
    text = entry["text"].as_s.sub("%%", "%define lr.keep-unreachable-state #{keep}\n%define lr.eliminate-unit-rules #{unit}\n%%")
    grammar, states = ConflictCountCases.build(text, mode)
    states.states.each(&.reduces.reverse!) if shuffled
    table = Lrama::TableBuilder.new(states, grammar, preserve_unit_rules: preserve)
    runtime = table.to_tables
    defaults = states.states.map { |state| {state.id, state.default_reduction_rule.try(&.id)} }
    expected_defaults = states.states.map { |state| state.default_reduction_rule.try { |rule| (rule.id || raise "Missing rule id") + 1 } || 0 }
    raise "Invalid default encoding" unless table.yydefact == expected_defaults
    JSON.parse({name: entry["name"], mode: mode, keep: keep, shuffled: shuffled, unit: unit, preserve: preserve,
                raw: raw(table), metadata: {table.yyrbase, table.yyrgoto, table.yydlen, table.yydbase, table.yydgoto, table.yyunit},
                defaults: defaults, matrices: matrices(table, states), runtime_raw: raw(runtime), runtime_matrices: matrices(runtime, states)}.to_json)
  end

  def self.dominance_records
    grammar, _ = ConflictCountCases.build(File.read("spec/fixtures/vendor/context/dominance.y"))
    state = Lrama::State.new(0, grammar.terms.first, [] of Lrama::State::Item)
    reduces = %w[plain low mid high left right nonassoc].map do |name|
      rule = grammar.rules.find { |candidate| candidate.lhs.try(&.name) == name } || raise "Missing dominance rule"
      Lrama::State::Action::Reduce.new(Lrama::State::Item.new(rule, rule.rhs!.size))
    end
    result = [] of JSON::Any
    ([nil] of String?).concat(%w[NONE LOW MID HIGH LEFT RIGHT NONASSOC]).each do |name|
      token = grammar.terms.find { |term| term.name == (name || "NONE") } || raise "Missing dominance token"
      shift = name ? Lrama::State::Action::Shift.new(state, token, [] of Lrama::State::Item, state) : nil
      entry = Lrama::State::InadequacyAnnotation.new(state, token, [] of Lrama::State::InadequacyAnnotation::Action, Lrama::State::InadequacyAnnotation::ContributionMatrix.new)
      (0..3).each do |count|
        reduces.each_combination(count) do |subset|
          [subset, subset.reverse].each do |ordered|
            actions = ordered.map(&.as(Lrama::State::InadequacyAnnotation::Action))
            actions << shift if shift
            before = actions.dup
            winner = entry.resolve_conflict(actions)
            raise "Input actions mutated" unless actions == before
            result << JSON.parse({shift: name, reductions: ordered.map(&.rule.id), winner: winner.map { |action| action.is_a?(Lrama::State::Action::Shift) ? "shift" : action.rule.id.to_s }}.to_json)
          end
        end
      end
    end
    result
  end

  def self.records
    result = [] of JSON::Any
    JSON.parse(File.read("spec/fixtures/vendor/context/cases.json")).as_a.each do |entry|
      ["lalr", "ielr"].each do |mode|
        [false, true].each do |keep|
          [false, true].each do |shuffled|
            [false, true].each do |unit|
              [false, true].each do |preserve|
                result << observe(entry, mode, keep, shuffled, unit, preserve)
              end
            end
          end
        end
      end
    end
    result
  end
end
