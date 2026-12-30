require 'json'
root = File.expand_path(ARGV.fetch(0))
raise 'Unexpected source pin' unless IO.popen(['git', '-C', root, 'rev-parse', 'HEAD'], &:read).strip == '15a5a018d11f59d04503b7591ce716d35f2bb565'
$LOAD_PATH.unshift(File.join(root, 'lib'))
require 'lrama'
require 'lrama/pipeline'

def action(table, state, token)
  base = table.yypact[state]
  index = base + token
  if base != table.yypact_ninf && index >= 0 && index <= table.yylast && table.yycheck[index] == token
    value = table.yytable[index]
    return value == table.yytable_ninf ? 0 : value
  end
  -table.yydefact[state]
end

def goto_state(table, state, sequence)
  index = table.yypgoto[sequence] + state
  index >= 0 && index <= table.yylast && table.yycheck[index] == state ? table.yytable[index] : table.yydefgoto[sequence]
end

def metadata(table)
  %w[yyrbase yyrgoto yydlen yydbase yydgoto yyunit].to_h { |name| [name, table.public_send(name)] }
end

if ARGV[1] == '--metadata'
  pipeline = Lrama::Pipeline.new
  grammar = pipeline.build_grammar(File.read(ARGV.fetch(2)), 'metadata.y')
  puts JSON.pretty_generate(metadata(Lrama::Context.new(pipeline.compute_states(grammar))))
  exit
end

JSON.parse(File.read(ARGV[1] || 'spec/fixtures/vendor/tables/cases.json')).each do |entry|
  %w[lalr ielr].each do |mode|
    [false, true].each do |keep|
      [false, true].each do |shuffled|
        source = entry.fetch('text').sub('%%', "%define lr.type #{mode}\n%define lr.keep-unreachable-state #{keep}\n%%")
        pipeline = Lrama::Pipeline.new
        grammar = pipeline.build_grammar(source, 'tables.y')
        states = pipeline.compute_states(grammar)
        states.states.each { |state| state.reduces = state.reduces.reverse } if shuffled
        table = Lrama::Context.new(states)
        puts JSON.generate(name: entry.fetch('name'), mode: mode, keep: keep, shuffled: shuffled,
          count: states.states.size,
          actions: states.states.map { |state| grammar.terms.map { |term| action(table, state.id, term.number) } },
          gotos: states.states.map { |state| states.nterms.each_index.map { |index| goto_state(table, state.id, index) } },
          metadata: metadata(table),
          raw: [table.yypact,table.yypgoto,table.yydefact,table.yydefgoto,table.yytable,table.yycheck,
                table.yyr1,table.yyr2,table.yylast,table.yypact_ninf,table.yytable_ninf,table.yyfinal])
      end
    end
  end
end
