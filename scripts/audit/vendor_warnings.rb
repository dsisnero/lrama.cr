require 'json'
require 'stringio'
root = File.expand_path(ARGV.fetch(0))
if File.exist?(File.join(root, '.git')) || !ARGV.include?('--receipt')
  raise 'Unexpected source pin' unless IO.popen(['git', '-C', root, 'rev-parse', 'HEAD'], &:read).strip == '15a5a018d11f59d04503b7591ce716d35f2bb565'
  raise 'Dirty source' unless system('git', '-C', root, 'diff', '--quiet', 'HEAD', '--')
end
require File.join(root, 'lib/lrama')
records = JSON.parse(File.read('spec/fixtures/vendor/warnings/cases.json', encoding: 'UTF-8')).map do |entry|
  value = begin
    if entry.fetch('kind') == 'options'
      options = Lrama::OptionParser.new.parse(entry.fetch('args') + ['-', 'warning.y'])
      {warnings: !!options.warnings, options: options.warning_opts}
    else
      grammar = Lrama::Parser.new(entry.fetch('text'), 'warning.y').parse
      grammar.prepare
      case entry.fetch('kind')
      when 'provenance'
        {builders: grammar.rule_builders.map { |b| [b.explicit_empty, b.rhs.size] }, parameterized: grammar.parameterized_resolver.rules.map { |r| r.rhs.map(&:explicit_empty) }}
      else
        output = StringIO.new
        logger = Lrama::Logger.new(output)
        if ['conflicts', 'all'].include?(entry.fetch('kind'))
          states = Lrama::States.new(grammar, Lrama::Tracer.new(StringIO.new))
          states.compute
          if entry.fetch('kind') == 'all'
            warnings = Lrama::Warnings.new(logger, entry.fetch('enabled'), entry.fetch('options', {}).transform_keys(&:to_sym))
            warnings.warn_inline_midrules(grammar)
            warnings.warn(grammar, states)
          else
            Lrama::Warnings::Conflicts.new(logger, entry.fetch('enabled'), counterexamples: entry.fetch('counterexamples', false)).warn(states)
          end
        else
          Lrama::Warnings::ImplicitEmpty.new(logger, entry.fetch('enabled')).warn(grammar)
        end
        output.string
      end
    end
  rescue StandardError => e
    raise unless entry.fetch('kind') == 'options'
    {error: e.message}
  end
  {name: entry.fetch('name'), value: value}
end
if ARGV.include?('--receipt')
  expected = File.readlines('spec/fixtures/vendor/warnings/oracle.jsonl', encoding: 'UTF-8').map { |line| JSON.parse(line) }
  raise 'Frozen-source warning observations changed' unless records.map { |row| JSON.parse(row.to_json) } == expected
  puts({version: 1, tests: [{id: 'vendor-warnings-source', collected: records.size, executed: records.size, passed: records.size, skipped: 0}]}.to_json)
else
  records.each { |row| puts row.to_json }
end
