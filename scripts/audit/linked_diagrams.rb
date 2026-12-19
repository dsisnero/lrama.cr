require 'json'
require 'stringio'
require 'rexml/document'
source_root = ARGV.fetch(0, 'lrama')
require File.expand_path('lib/lrama', source_root)
require 'railroad_diagrams'

observations = []
JSON.parse(File.read('spec/fixtures/linked_diagrams/cases.json')).each do |entry|
  grammar = if entry['source']
              Lrama::Parser.new(entry.fetch('source'), 'diagram.y').parse.tap(&:prepare)
            else
              Struct.new(:rules).new([]).tap do |value|
                entry.fetch('rules').each do |rule|
                  lhs = Lrama::Grammar::Symbol.new(id: Lrama::Grammar::Symbol::Id.new(name: rule.fetch('name'), kind: :ident), term: false)
                  rhs = rule.fetch('rhs').map do |symbol|
                    Lrama::Grammar::Symbol.new(id: Lrama::Grammar::Symbol::Id.new(name: symbol.fetch('name'), kind: :ident), term: symbol.fetch('term'))
                  end
                  value.rules << Lrama::Grammar::Rule.new(lhs: lhs, rhs: rhs)
                end
              end
            end
  before = grammar.rules.map { |rule| [rule.display_name, rule.rhs.map(&:object_id), rule.original_rule&.object_id] }
  output = StringIO.new
  diagram = Lrama::Diagram.new(out: output, grammar: grammar)
  sections = diagram.linked_sections.map do |section|
    svg = REXML::Document.new(section.fetch(:svg))
    labels = REXML::XPath.match(svg, '//text').map(&:text)
    links = REXML::XPath.match(svg, '//*[@href]').map { |node| node.attributes['href'] }
    [section.fetch(:name), section.fetch(:id), labels, links, section.fetch(:referenced_by)]
  end
  diagram.render
  html = output.string
  ids = html.scan(/\bid="([^"]+)"/).flatten
  targets = html.scan(/\bhref="#([^"]+)"/).flatten
  output.truncate(0); output.rewind; diagram.render
  after = grammar.rules.map { |rule| [rule.display_name, rule.rhs.map(&:object_id), rule.original_rule&.object_id] }
  observations << [entry.fetch('name'), sections, targets - ids, html.include?('<pre'), html.include?('<script'), before == after, html == output.string].to_json
end

if ARGV.include?('--receipt')
  abort 'Source diagram contract changed' unless observations == File.readlines('spec/fixtures/linked_diagrams/oracle.jsonl', chomp: true)
  puts JSON.generate(version: 1, tests: [{ id: 'linked-source', collected: observations.size, executed: observations.size, passed: observations.size, skipped: 0 }])
else
  puts observations
end
