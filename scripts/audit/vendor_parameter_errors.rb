require 'json'
require 'open3'
require 'stringio'
require 'fileutils'
require 'rbconfig'
root = File.expand_path(ARGV.fetch(0))
if File.exist?(File.join(root, '.git')) || !ARGV.include?('--receipt')
  raise 'Unexpected source pin' unless IO.popen(['git', '-C', root, 'rev-parse', 'HEAD'], &:read).strip == '15a5a018d11f59d04503b7591ce716d35f2bb565'
  raise 'Dirty source' unless system('git', '-C', root, 'diff', '--quiet', 'HEAD', '--')
end
require File.join(root, 'lib/lrama')
folder = 'temp/vendor-parameter-errors'
FileUtils.mkdir_p(folder)
records = JSON.parse(File.read('spec/fixtures/vendor/parameter_errors/cases.json', encoding: 'UTF-8')).map do |entry|
  value = if entry.fetch('kind') == 'cli'
    input = "#{folder}/input.y"
    output = "#{folder}/parser.out"
    report = "#{folder}/report.out"
    File.write(input, entry.fetch('text'))
    File.write(output, "existing output\n")
    File.write(report, "existing report\n")
    stdout, stderr, status = Open3.capture3(RbConfig.ruby, '-EUTF-8', File.join(root, 'exe/lrama'), "--define=lr.type=#{entry.fetch('mode')}", '--report=states', "--report-file=#{report}", '-o', output, input)
    raise 'Source process failed outside CLI contract' unless [0, 1].include?(status.exitstatus)
    [status.exitstatus, stdout, stderr, File.read(output) != "existing output\n", File.read(report) != "existing report\n"]
  else
    grammar = Lrama::Parser.new(entry.fetch('text'), 'definitions.y').parse
    query = "#{entry.fetch('call')}(#{entry.fetch('args').join(',')})"
    file = Lrama::Lexer::GrammarFile.new('resolver-query.y', query)
    location = Lrama::Lexer::Location.new(grammar_file: file, first_line: 1, first_column: 0, last_line: 1, last_column: query.length)
    args = entry.fetch('args').map { |name| Lrama::Grammar::Node::RuleRhs::Symbol.new(token: Lrama::Lexer::Token::Ident.new(s_value: name, location: location), location: location) }
    node = Lrama::Grammar::Node::RuleRhs::InstantiateRule.new(name: entry.fetch('call'), args: args, location: location)
    begin
      selected = grammar.parameterized_resolver.find_rule(node)
      {selected: grammar.parameterized_resolver.rules.index { |rule| rule.equal?(selected) }}
    rescue StandardError => e
      raise unless e.message.include?('Parameterized rule does not exist.') || e.message.include?('Invalid number of arguments.')
      {error: e.message}
    end
  end
  {name: entry.fetch('name'), value: value}
end
if ARGV.include?('--receipt')
  expected = File.readlines('spec/fixtures/vendor/parameter_errors/oracle.jsonl', encoding: 'UTF-8').map { |line| JSON.parse(line) }
  raise 'Source parameter-error observations changed' unless records.map { |row| JSON.parse(row.to_json) } == expected
  puts({version: 1, tests: [{id: 'vendor-parameter-errors-source', collected: records.size, executed: records.size, passed: records.size, skipped: 0}]}.to_json)
else
  records.each { |row| puts row.to_json }
end
