require "json"
require "stringio"
source = ARGV[0] ? File.expand_path(ARGV[0]) : File.expand_path("../../lrama", __dir__)
require File.join(source, "lib/lrama")

fixture = JSON.parse(File.read("spec/fixtures/conflict_counts/cases.json"))
%w[lalr ielr].each do |mode|
  fixture.each do |group, entries|
    entries.each do |entry|
      grammar = Lrama::Parser.new("%define lr.type #{mode}\n#{entry['text']}", "conflict_counts.y").parse
      grammar.prepare
      grammar.validate!
      states = Lrama::States.new(grammar, Lrama::Tracer.new(StringIO.new))
      states.compute
      states.compute_ielr if mode == "ielr"
      report = StringIO.new
      Lrama::Reporter::Conflicts.new.report(report, states)
      warnings = StringIO.new
      Lrama::Warnings::Conflicts.new(Lrama::Logger.new(warnings), true).warn(states)
      errors = StringIO.new
      status = 0
      begin
        states.validate!(Lrama::Logger.new(errors))
      rescue SystemExit => error
        status = error.status
      end
      details = states.states.map do |state|
        conflicts = state.conflicts.map do |conflict|
          reductions = conflict.is_a?(Lrama::State::ShiftReduceConflict) ? [conflict.reduce.rule.id] : [conflict.reduce1.rule.id, conflict.reduce2.rule.id]
          [conflict.type.to_s, conflict.symbols.map(&:name), reductions]
        end
        [state.id, state.sr_conflicts_count, state.rr_conflicts_count, conflicts,
         state.resolved_conflicts.map { |conflict| [conflict.symbol.name, conflict.reduce.rule.id, conflict.which.to_s] },
         state.reduces.map { |reduce| [reduce.rule.id, reduce.look_ahead&.map(&:name), reduce.selected_look_ahead.map(&:name)] },
         state.term_transitions.map { |shift| [shift.next_sym.name, !!shift.not_selected] }]
      end
      puts [mode, group, entry["name"], states.sr_conflicts_count, states.rr_conflicts_count, details, report.string, warnings.string, status, errors.string].to_json
    end
  end
end
