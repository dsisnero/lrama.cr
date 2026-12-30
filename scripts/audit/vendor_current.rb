require 'json'
require 'stringio'
root = File.expand_path(ARGV.fetch(0))
# Porting copies declared inputs into a verification tree without Git metadata.
# Live oracle runs check the frozen checkout; receipt runs bind the staged files
# through Porting's source baseline and input fingerprints.
if File.exist?(File.join(root, '.git')) || !ARGV.include?('--receipt')
  raise 'Unexpected source pin' unless IO.popen(['git', '-C', root, 'rev-parse', 'HEAD'], &:read).strip == '15a5a018d11f59d04503b7591ce716d35f2bb565'
  raise 'Dirty source' unless system('git', '-C', root, 'diff', '--quiet', 'HEAD', '--')
end
require File.join(root, 'lib/lrama')

class CurrentTraceIO < StringIO
  attr_reader :writes

  def initialize
    super
    @writes = []
  end

  def <<(value)
    @writes << value.to_s.dup
    super
  end
end

def site(value)
  return nil unless value
  [value.grammar_file.path, value.first_line, value.first_column, value.last_line, value.last_column, value.generate_error_message('declaration').chomp]
end

def constructor(entry)
  file = Lrama::Lexer::GrammarFile.new('current.y', entry.fetch('site_text', 'expr'))
  first_line, first_column, last_line, last_column = entry.fetch('site_coords', [1, 0, 1, 4])
  location = Lrama::Lexer::Location.new(grammar_file: file, first_line: first_line, first_column: first_column, last_line: last_line, last_column: last_column)
  id = Lrama::Grammar::Symbol::Id.new(name: entry.fetch('id', 'expr'), kind: entry.fetch('id_kind', 'ident').to_sym)
  tag = Lrama::Lexer::Token::Tag.new(s_value: entry.fetch('tag', '<i>'), location: location) unless entry.fetch('tag', '<i>').nil?
  plain = Lrama::Grammar::Type.new(id: id, tag: tag)
  explicit = Lrama::Grammar::Type.new(id: id, tag: tag, location: location)
  {available: true, location: site(explicit.location), id_same: explicit.id.equal?(id), tag_same: explicit.tag.equal?(tag), location_same: explicit.location.equal?(location), default_nil: plain.location.nil?, explicit_nil: Lrama::Grammar::Type.new(id: id, tag: nil, location: nil).location.nil?, equal_ignoring_location: explicit == plain}
end

if ARGV.include?('--rule-values')
  texts = ["%%\nexpr: ;\n%%\n", "%token NUM\n%%\nexpr: NUM;\n%%\n", "%token NUM\n%%\nexpr: %empty | NUM { 1; } NUM;\n%%\n"]
  texts.each_with_index do |text, index|
    grammar = Lrama::Parser.new(text, 'rule.y').parse
    grammar.prepare
    output = StringIO.new
    Lrama::Tracer.new(output, only_explicit: true).trace(grammar)
    puts ['trace', index, 'only_explicit_rules', output.string].to_json
  end
  exit
end

if ARGV.include?('--analysis')
  JSON.parse(File.read('spec/fixtures/analysis_reports/cases.json', encoding: 'UTF-8')).each do |entry|
    ['lalr', 'ielr'].each do |mode|
      {'explicit' => {only_explicit: true}, 'both-rules' => {rules: true, only_explicit: true}}.each do |name, options|
        text = entry.fetch('source').sub('%%', "%define lr.keep-unreachable-state true\n%%")
        grammar = Lrama::Parser.new(text, 'analysis.y').parse
        grammar.define['lr.type'] = mode
        grammar.prepare
        grammar.validate!
        output = StringIO.new
        tracer = Lrama::Tracer.new(output, **options)
        Lrama::Pipeline.new(tracer: tracer).compute_states(grammar)
        tracer.trace(grammar)
        puts ['trace', entry.fetch('name'), mode, name, output.string].to_json
      end
    end
  end
  exit
end

records = JSON.parse(File.read('spec/fixtures/vendor/current/cases.json', encoding: 'UTF-8')).map do |entry|
  value = if entry.fetch('kind') == 'constructor'
    constructor(entry)
  else
    grammar = Lrama::Parser.new(entry.fetch('text'), 'current.y').parse
    if entry.fetch('kind') == 'types'
      grammar.prepare if entry['prepare']
      grammar.types.map { |type| [type.id.name, type.id.kind.to_s, type.tag&.s_value, site(type.location)] }
    else
      grammar.prepare
      output = CurrentTraceIO.new
      options = {rules: entry.fetch('rules', false)}
      options[:only_explicit] = entry['enabled'] if entry.key?('enabled')
      tracer = entry['via'] == 'wrapper' ? Lrama::Tracer.new(output, **options) : Lrama::Tracer::OnlyExplicitRules.new(output, **options, ignored: true)
      entry.fetch('repeat', 1).times { tracer.trace(grammar) }
      entry['chunks'] ? {text: output.string, writes: output.writes} : output.string
    end
  end
  {name: entry.fetch('name'), kind: entry.fetch('kind'), value: value}
end
if ARGV.include?('--receipt')
  expected = File.readlines('spec/fixtures/vendor/current/oracle.jsonl', encoding: 'UTF-8').map { |line| JSON.parse(line) }
  raise 'Frozen source observations changed' unless records.map { |row| JSON.parse(JSON.generate(row)) } == expected
  puts JSON.generate(version: 1, tests: [{id: 'vendor-current-source', collected: records.size, executed: records.size, passed: records.size, skipped: 0}])
else
  records.each { |record| puts JSON.generate(record) }
end
