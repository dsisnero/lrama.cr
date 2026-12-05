require "../../spec/support/conflict_counts"

fixture = JSON.parse(File.read("spec/fixtures/conflict_counts/cases.json"))
["lalr", "ielr"].each do |mode|
  fixture.as_h.each do |group, entries|
    entries.as_a.each do |entry|
      _, states = ConflictCountCases.build(entry["text"].as_s, mode)
      report = IO::Memory.new
      Lrama::Reporter::Conflicts.new.report(report, states)
      warnings = IO::Memory.new
      Lrama::Warnings::Conflicts.new(Lrama::Logger.new(warnings), true).warn(states)
      errors = IO::Memory.new
      status = 0
      begin
        states.validate!(Lrama::Logger.new(errors))
      rescue Lrama::States::ConflictError
        status = 1
      end
      details = states.states.map do |state|
        conflicts = state.conflicts.map do |conflict|
          reductions = case conflict
                       when Lrama::State::ShiftReduceConflict  then [conflict.reduce.rule.id]
                       when Lrama::State::ReduceReduceConflict then [conflict.reduce1.rule.id, conflict.reduce2.rule.id]
                       end
          [conflict.type.to_s, conflict.symbols.map(&.name), reductions]
        end
        [state.id, state.sr_conflicts_count, state.rr_conflicts_count, conflicts,
         state.resolved_conflicts.map { |conflict| [conflict.symbol.name, conflict.reduce.rule.id, conflict.which.to_s] },
         state.reduces.map { |reduce| [reduce.rule.id, reduce.look_ahead.try(&.map(&.name)), reduce.selected_look_ahead.map(&.name)] },
         state.term_transitions.map { |shift| [shift.next_sym.name, !!shift.not_selected] }]
      end
      puts [mode, group, entry["name"].as_s, states.sr_conflicts_count, states.rr_conflicts_count, details, report.to_s, warnings.to_s, status, errors.to_s].to_json
    end
  end
end
