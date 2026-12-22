require 'json'
require File.expand_path('lib/lrama',ARGV.fetch(1,'lrama'))
entry=JSON.parse(File.read('spec/fixtures/rule_code_projections/c_execution.json')).fetch(Integer(ARGV.fetch(2)))
grammar=Lrama::Parser.new(entry.fetch('grammar'),'execution.y').parse
grammar.prepare
rule=entry.fetch('midrule') ? grammar.rules.find { |value| value.position_in_original_rule_rhs } : grammar.rules.last
union=entry.fetch('union')
member=union ? '.value' : ''
text=File.read('spec/fixtures/rule_code_projections/c_driver.c')
values={'VALUE_TYPE'=>union ? 'typedef union { int value; int other; } Value;' : 'typedef int Value;', 'INITIALIZE'=>"values[i]#{member} = 7;", 'ZERO'=>"yyval#{member} = 0;", 'ASSIGN'=>entry.fetch('values').each_with_index.map { |value,index| "yyvsp[#{index-entry.fetch('values').size+1}]#{member} = #{value};" }.join("\n"), 'ACTION'=>rule.translated_code(grammar), 'NAME'=>entry.fetch('name'), 'RESULT'=>"yyval#{member}"}
values.each { |key,value| text=text.gsub("@#{key}@",value) }
File.write(ARGV.fetch(0),text)
