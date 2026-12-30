require 'json'
require 'stringio'

root = File.expand_path(ARGV.fetch(0))
pin = IO.popen(['git', '-C', root, 'rev-parse', 'HEAD'], &:read).strip
raise 'Unexpected analysis source revision' unless pin == '15a5a018d11f59d04503b7591ce716d35f2bb565'
$LOAD_PATH.unshift(File.join(root, 'lib'))
require 'lrama'
require 'lrama/pipeline'

JSON.parse(File.read('spec/fixtures/vendor/analysis/report_cases.json')).each do |entry|
  [false, true].each do |keep|
    source = (keep ? "%define lr.keep-unreachable-state true\n" : '') + entry.fetch('source')
    pipeline = Lrama::Pipeline.new
    grammar = pipeline.build_grammar(source, 'analysis.y')
    states = pipeline.compute_states(grammar)
    output = StringIO.new
    Lrama::Reporter::Ielr.new(ielr: true).report(output, states)
    lookbacks = states.lookback_relation.map do |id, rules|
      [id, rules.map do |rule, gotos|
        [rule, gotos.map { |goto| [goto.from_state.id, goto.next_sym.number, goto.to_state.id] }.sort]
      end.sort_by(&:first)]
    end.sort_by(&:first)
    lookaheads = states.la.map do |id, rules|
      [id, rules.map { |rule, terms| [rule, terms.map(&:number).sort] }.sort_by(&:first)]
    end.sort_by(&:first)
    puts JSON.generate(name: entry.fetch('name'), keep: keep, count: states.states.size,
                       creation_ids: states.states_in_creation_order.map(&:id), report: output.string,
                       lookbacks: lookbacks, lookaheads: lookaheads)
  end
end
