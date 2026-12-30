require 'json'
root = File.expand_path(ARGV.fetch(0))
raise 'Unexpected source pin' unless IO.popen(['git','-C',root,'rev-parse','HEAD'], &:read).strip == '15a5a018d11f59d04503b7591ce716d35f2bb565'
$LOAD_PATH.unshift(File.join(root,'lib'))
require 'lrama'
require 'lrama/pipeline'
def raw(table)
  %w[yypact yypgoto yydefact yydefgoto yytable yycheck yyr1 yyr2 yylast yypact_ninf yytable_ninf yyfinal].map { |name| table.public_send(name) }
end
cases = JSON.parse(File.read('spec/fixtures/vendor/tables/cases.json'))
cases << { 'name'=>'metadata', 'text'=>File.read('spec/fixtures/vendor/tables/metadata.y') }
cases.each do |entry|
  %w[lalr ielr].product([false,true],[false,true],[false,true],[false,true]).each do |mode,keep,shuffled,unit,preserve|
    text = entry.fetch('text').sub('%%', "%define lr.type #{mode}\n%define lr.keep-unreachable-state #{keep}\n%define lr.eliminate-unit-rules #{unit}\n%%")
    pipeline=Lrama::Pipeline.new
    grammar=pipeline.build_grammar(text,'unit.y')
    states=pipeline.compute_states(grammar)
    states.states.each { |state| state.reduces=state.reduces.reverse } if shuffled
    table=Lrama::Context.new(states,preserve_unit_rules:preserve)
    puts JSON.generate(name:entry.fetch('name'),mode:mode,keep:keep,shuffled:shuffled,unit:unit,preserve:preserve,
      raw:raw(table),metadata:%w[yyrbase yyrgoto yydlen yydbase yydgoto yyunit].map { |name| table.public_send(name) },
      runtime_raw:raw(Lrama::Context.new(states,preserve_unit_rules:true)))
  end
end
