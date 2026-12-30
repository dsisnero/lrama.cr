require 'json'
require 'stringio'
require_relative '../../lrama/lib/lrama'

def build(source, mode, tracer = Lrama::Tracer.new(StringIO.new))
  # Explicit old-pin graph policy; latest default behavior has its own gate.
  grammar = Lrama::Parser.new(source.sub("%%", "%define lr.keep-unreachable-state true\n%%"), 'analysis.y').parse
  grammar.define['lr.type'] = mode
  grammar.prepare
  grammar.validate!
  states = Lrama::States.new(grammar, tracer)
  states.compute
  states.compute_ielr if mode == 'ielr'
  [grammar, states]
end

def tables(states)
  table = Lrama::Context.new(states)
  [table.yypact, table.yypgoto, table.yydefact, table.yydefgoto, table.yytable, table.yycheck,
   table.yyr1, table.yyr2, table.yylast, table.yypact_ninf, table.yytable_ninf, table.yyfinal].to_json
end
profiles = {
  'base' => {}, 'grammar' => {grammar: true}, 'usage' => {rules: true, terms: true},
  'details' => {grammar: true, itemsets: true, lookaheads: true, solved: true},
  'verbose' => {grammar: true, verbose: true}, 'ielr' => {ielr: true},
  'combined' => {grammar: true, rules: true, terms: true, itemsets: true, lookaheads: true, solved: true, ielr: true, verbose: true}
}
traces = {'none' => {}, 'rules' => {rules: true}, 'explicit' => {only_explicit: true},
          'both-rules' => {rules: true, only_explicit: true}, 'actions' => {actions: true},
          'closure' => {closure: true}, 'automaton' => {automaton: true}, 'rule-actions' => {rules: true, actions: true}}
JSON.parse(File.read('spec/fixtures/analysis_reports/cases.json')).each do |entry|
  ['lalr','ielr'].each do |mode|
    grammar, states = build(entry['source'], mode)
    before = tables(states)
    selected = profiles.dup
    selected['counterexamples'] = {counterexamples: true} if ['sr','rr','duplicate-rules'].include?(entry['name'])
    selected.each do |name, options|
      output = StringIO.new
      reporter = Lrama::Reporter.new(**options)
      reporter.report(output, states)
      first = output.string.dup
      repeated = StringIO.new
      reporter.report(repeated, states)
      puts ['report',entry['name'],mode,name,first,first == repeated.string,before == tables(states)].to_json
    end
    puts ['annotations',entry['name'],mode,states.states.map { |state| [state.id,state.annotation_list.map(&:to_s)] }].to_json
    traces.each do |name, options|
      output = StringIO.new
      traced, _ = build(entry['source'],mode,Lrama::Tracer.new(output,**options))
      Lrama::Tracer.new(output,**options).trace(traced)
      puts ['trace',entry['name'],mode,name,output.string].to_json
    end
  end
end
