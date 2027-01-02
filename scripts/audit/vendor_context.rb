require 'json'
root=File.expand_path(ARGV.fetch(0))
if File.exist?(File.join(root,'.git')) || !ARGV.include?('--receipt')
  raise 'Unexpected source pin' unless IO.popen(['git','-C',root,'rev-parse','HEAD'], &:read).strip=='15a5a018d11f59d04503b7591ce716d35f2bb565'
  raise 'Dirty source' unless system('git','-C',root,'diff','--quiet','HEAD','--')
end
require File.join(root,'lib/lrama')
require File.join(root,'lib/lrama/pipeline')
def raw(table)
  %w[yypact yypgoto yydefact yydefgoto yytable yycheck yyr1 yyr2 yylast yypact_ninf yytable_ninf yyfinal].map { |name| table.public_send(name) }
end
def matrices(table,states)
  [states.states.map { |s| states.terms.map do |t|
    base=table.yypact[s.id];index=base+t.number
    if base!=table.yypact_ninf && index>=0 && index<=table.yylast && table.yycheck[index]==t.number
      value=table.yytable[index];value==table.yytable_ninf ? 0 : value
    else -table.yydefact[s.id]
    end
  end },states.states.map { |s| states.nterms.each_index.map do |i|
    index=table.yypgoto[i]+s.id
    index>=0 && index<=table.yylast && table.yycheck[index]==s.id ? table.yytable[index] : table.yydefgoto[i]
  end }]
end
records=[];coverage=[]
JSON.parse(File.read('spec/fixtures/vendor/context/cases.json')).each do |entry|
 %w[lalr ielr].product([false,true],[false,true],[false,true],[false,true]).each do |mode,keep,shuffled,unit,preserve|
  text=entry.fetch('text').sub('%%',"%define lr.type #{mode}\n%define lr.keep-unreachable-state #{keep}\n%define lr.eliminate-unit-rules #{unit}\n%%")
  pipeline=Lrama::Pipeline.new;grammar=pipeline.build_grammar(text,'context.y');states=pipeline.compute_states(grammar)
  states.states.each { |s| s.reduces=s.reduces.reverse } if shuffled
  table=Lrama::Context.new(states,preserve_unit_rules:preserve);runtime=Lrama::Context.new(states,preserve_unit_rules:true)
  raise 'Invalid default encoding' unless table.yydefact==states.states.map { |s| s.default_reduction_rule ? s.default_reduction_rule.id+1 : 0 }
  records << {name:entry.fetch('name'),mode:mode,keep:keep,shuffled:shuffled,unit:unit,preserve:preserve,
    raw:raw(table),metadata:%w[yyrbase yyrgoto yydlen yydbase yydgoto yyunit].map { |name| table.public_send(name) },
    defaults:states.states.map { |s| [s.id,s.default_reduction_rule&.id] },matrices:matrices(table,states),runtime_raw:raw(runtime),runtime_matrices:matrices(runtime,states)}
  unless unit && !preserve
   vectors=table.instance_variable_get(:@_actions).select { |a| a[0]<states.states.size }
   shared=vectors.group_by { |a| a[1].object_id }.values.select { |v| v.size>1 }.map { |v| v.map(&:first) }
   shared.each { |ids| raise 'Shared row crosses closure identity' unless ids.map { |id| states.states[id].shared_closure.object_id }.uniq.size==1 }
   coverage << {name:entry.fetch('name'),mode:mode,keep:keep,shuffled:shuffled,unit:unit,preserve:preserve,shared_rows:shared,
    default_count:states.states.count { |s| s.default_reduction_rule },disabled_shifts:states.states.count { |s| s.not_selected_shifts!=0 },
    nonassoc_default:states.states.count { |s| s.default_reduction_rule && s.resolved_conflicts.any? { |c| c.which==:error } },
    nonassoc_no_default:states.states.count { |s| !s.default_reduction_rule && s.resolved_conflicts.any? { |c| c.which==:error } }}
  end
 end
end
raise 'Context coverage incomplete' unless coverage.any? { |c| c[:name]=='shared-pure' && c[:shared_rows].any? { |ids| ids.size>=3 } } && coverage.any? { |c| c[:nonassoc_no_default]>0 } && coverage.any? { |c| c[:nonassoc_default]>0 } && coverage.any? { |c| c[:disabled_shifts]>0 }
def dominance_records
 results=[]
 grammar=Lrama::Pipeline.new.build_grammar(File.read('spec/fixtures/vendor/context/dominance.y'),'dominance.y')
 state=Lrama::State.new(0,grammar.terms.first,[])
 reduces=%w[plain low mid high left right nonassoc].map do |name|
  rule=grammar.rules.find { |r| r.lhs.name==name }
  Lrama::State::Action::Reduce.new(Lrama::State::Item.new(rule:rule,position:rule.rhs.size))
 end
 [nil,*%w[NONE LOW MID HIGH LEFT RIGHT NONASSOC]].each do |name|
  token=grammar.terms.find { |t| t.name==(name || 'NONE') }
  shift=name && Lrama::State::Action::Shift.new(state,token,[],state)
  entry=Lrama::State::InadequacyAnnotation.new(state,token,[],{})
  (0..3).each do |count|
   reduces.combination(count).each do |subset|
    [subset,subset.reverse].each do |ordered|
     actions=shift ? [*ordered,shift] : ordered
     before=actions.dup
     winner=entry.resolve_conflict(actions)
     raise 'Input actions mutated' unless actions==before
     results << {shift:name,reductions:ordered.map { |a| a.rule.id },winner:winner.map { |a| a.is_a?(Lrama::State::Action::Shift) ? 'shift' : a.rule.id.to_s }}
    end
   end
  end
 end
 results
end
if ARGV.include?('--dominance')
 dominance_records.each { |r| puts r.to_json };exit
end
if ARGV.include?('--coverage')
 puts JSON.pretty_generate(coverage)
elsif ARGV.include?('--receipt')
 expected=File.readlines('spec/fixtures/vendor/context/oracle.jsonl').map { |line| JSON.parse(line) };raise 'Source context observations changed' unless records.map { |r| JSON.parse(r.to_json) }==expected
 dominance=dominance_records
 raise 'Source dominance observations changed' unless dominance==File.readlines('spec/fixtures/vendor/context/dominance.jsonl').map { |line| JSON.parse(line,symbolize_names:true) }
 count=records.size+dominance.size
 puts({version:1,tests:[{id:'vendor-context-source',collected:count,executed:count,passed:count,skipped:0}]}.to_json)
else
 records.each { |r| puts r.to_json }
end
