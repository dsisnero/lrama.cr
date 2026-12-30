require 'json'
require File.expand_path('lib/lrama', ARGV.fetch(1))
require File.expand_path('lib/lrama/pipeline', ARGV.fetch(1))

entry = JSON.parse(File.read(ARGV[4] || 'spec/fixtures/vendor/inline_execution.json')).fetch(Integer(ARGV.fetch(2)))
grammar = Lrama::Pipeline.new.build_grammar(entry.fetch('source'), 'inline_execution.y')
if (projection = ARGV[3]) && projection != '-'
  rows = JSON.parse(File.read(projection))
  actual = grammar.rules.reject { |rule| rule.lhs.name == '$accept' }
  expected = actual.map { |rule| { 'lhs' => rule.lhs.name, 'rhs' => rule.rhs.map(&:name) } }
  raise 'Native/source production shapes differ' unless rows.map { |row| row.slice('lhs', 'rhs') } == expected
  actual.zip(rows).each do |rule, row|
    next unless row.fetch('code')
    location = rule.token_code&.location || rule._lhs_location
    raise 'Projected action has no source origin' unless location
    rule.token_code = Lrama::Lexer::Token::UserCode.new(s_value: row.fetch('code'), location: location)
  end
end
states = Lrama::States.new(grammar, Lrama::Tracer.new(Lrama::Logger.new))
states.compute
File.open(ARGV.fetch(0), 'w') do |out|
  Lrama::Output.new(out: out, output_file_path: ARGV.fetch(0), template_name: 'bison/yacc.c',
                    grammar_file_path: 'inline_execution.y', context: Lrama::Context.new(states), grammar: grammar).render
end
