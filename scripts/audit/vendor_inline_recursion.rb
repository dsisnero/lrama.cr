require 'json'
require 'open3'
require 'fileutils'
require 'rbconfig'
root = File.expand_path(ARGV.fetch(0))
if File.exist?(File.join(root, '.git')) || !ARGV.include?('--receipt')
  raise 'Unexpected source pin' unless IO.popen(['git', '-C', root, 'rev-parse', 'HEAD'], &:read).strip == '15a5a018d11f59d04503b7591ce716d35f2bb565'
  raise 'Dirty source' unless system('git', '-C', root, 'diff', '--quiet', 'HEAD', '--')
end
require File.join(root, 'lib/lrama')
def category(error)
  case error
  when Lrama::Grammar::Inline::Validator::RecursiveInlineError then 'recursive'
  when Lrama::Grammar::Inline::Validator::StartSymbolInlineError then 'start'
  else 'other'
  end
end
folder = 'temp/vendor-inline-recursion'
FileUtils.mkdir_p(folder)
records = JSON.parse(File.read('spec/fixtures/vendor/recursion/cases.json', encoding: 'UTF-8')).map do |entry|
  value = if entry.fetch('kind') == 'cli'
    input = "#{folder}/input.y"; output = "#{folder}/parser.out"; report = "#{folder}/report.out"
    File.write(input, entry.fetch('text')); File.write(output, "existing output\n"); File.write(report, "existing report\n")
    stdout, stderr, status = Open3.capture3(RbConfig.ruby, '-EUTF-8', File.join(root, 'exe/lrama'), "--define=lr.type=#{entry.fetch('mode')}", '--report=states', "--report-file=#{report}", '-o', output, input)
    raise 'Unexpected source process status' unless [0, 1].include?(status.exitstatus)
    [status.exitstatus, stdout, stderr, File.read(output) != "existing output\n", File.read(report) != "existing report\n"]
  else
    grammar = Lrama::Parser.new(entry.fetch('text'), entry.fetch('kind') == 'injected' ? 'target.y' : 'recursion.y').parse
    if entry.fetch('kind') == 'injected'
      grammar.parameterized_resolver.rules = Lrama::Parser.new(entry.fetch('donor'), 'donor.y').parse.parameterized_rules
    end
    operation = lambda do
      if entry.fetch('kind') == 'validator'
        start = grammar.nodes.grep(Lrama::Grammar::Node::StartDecl).first&.id
        Lrama::Grammar::Inline::Validator.new(grammar.parameterized_resolver, start).validate!(no_inline: entry.fetch('no_inline'))
        ['ok']
      else
        grammar.prepare
        ['ok', grammar.rules.map { |rule| [rule.lhs.name, rule.rhs.map(&:name)] }]
      end
    rescue StandardError => e
      raise if e.is_a?(NoMethodError)
      ['error', category(e), e.message]
    end
    entry.fetch('kind') == 'validator' ? [operation.call, operation.call] : operation.call
  end
  {name: entry.fetch('name'), value: value}
end
if ARGV.include?('--receipt')
  expected = File.readlines('spec/fixtures/vendor/recursion/oracle.jsonl', encoding: 'UTF-8').map { |line| JSON.parse(line) }
  raise 'Source recursion observations changed' unless records.map { |row| JSON.parse(row.to_json) } == expected
  puts({version: 1, tests: [{id: 'vendor-recursion-source', collected: records.size, executed: records.size, passed: records.size, skipped: 0}]}.to_json)
else
  records.each { |row| puts row.to_json }
end
