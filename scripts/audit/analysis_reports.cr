require "../../spec/support/analysis_reports"

profiles = {
  "base"     => {} of Symbol => Bool,
  "grammar"  => {:grammar => true},
  "usage"    => {:rules => true, :terms => true},
  "details"  => {:grammar => true, :itemsets => true, :lookaheads => true, :solved => true},
  "verbose"  => {:grammar => true, :verbose => true},
  "ielr"     => {:ielr => true},
  "combined" => {:grammar => true, :rules => true, :terms => true, :itemsets => true, :lookaheads => true, :solved => true, :ielr => true, :verbose => true},
}
trace_profiles = {
  "none"         => {} of Symbol => Bool,
  "rules"        => {:rules => true},
  "explicit"     => {:only_explicit => true},
  "both-rules"   => {:rules => true, :only_explicit => true},
  "actions"      => {:actions => true},
  "closure"      => {:closure => true},
  "automaton"    => {:automaton => true},
  "rule-actions" => {:rules => true, :actions => true},
}
JSON.parse(File.read("spec/fixtures/analysis_reports/cases.json")).as_a.each do |entry|
  # The ordinary pinned oracle predates default unreachable-state pruning.
  source = entry["source"].as_s.sub("%%", "%define lr.keep-unreachable-state true\n%%")
  ["lalr", "ielr"].each do |mode|
    grammar, states = AnalysisReports.build(source, mode)
    before = AnalysisReports.tables(grammar, states)
    selected = profiles.dup
    selected["counterexamples"] = {:counterexamples => true} if entry["name"].as_s.in?({"sr", "rr", "duplicate-rules"})
    selected.each do |name, options|
      output = IO::Memory.new
      reporter = Lrama::Reporter.new(options)
      reporter.report(output, states)
      first = output.to_s.dup
      repeated = IO::Memory.new
      reporter.report(repeated, states)
      puts ["report", entry["name"].as_s, mode, name, first, first == repeated.to_s, before == AnalysisReports.tables(grammar, states)].to_json
    end
    puts ["annotations", entry["name"].as_s, mode, states.states.map { |state| {state.id, state.annotation_list.map(&.to_s)} }].to_json
    trace_profiles.each do |name, options|
      output = IO::Memory.new
      traced, _ = AnalysisReports.build(source, mode, Lrama::Tracer.new(output, options))
      Lrama::Tracer.new(output, options).trace(traced)
      puts ["trace", entry["name"].as_s, mode, name, output.to_s].to_json
    end
  end
end
