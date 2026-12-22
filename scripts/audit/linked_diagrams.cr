require "json"
require "../../src/lrama"

observations = [] of String
JSON.parse(File.read("spec/fixtures/linked_diagrams/cases.json")).as_a.each do |entry|
  grammar = if source = entry["source"]?
              value = Lrama::GrammarParser.new(Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("diagram.y", source.as_s))).parse
              value.prepare
              value
            else
              value = Lrama::Grammar.new
              entry["rules"].as_a.each do |rule|
                lhs = Lrama::Grammar::Symbol.new(id: Lrama::Grammar::Symbol::Id.new(name: rule["name"].as_s, kind: :ident), term: false)
                rhs = rule["rhs"].as_a.map do |symbol|
                  Lrama::Grammar::Symbol.new(id: Lrama::Grammar::Symbol::Id.new(name: symbol["name"].as_s, kind: :ident), term: symbol["term"].as_bool)
                end
                value.rules << Lrama::Grammar::Rule.new(lhs: lhs, rhs: rhs)
              end
              value
            end
  before = grammar.rules.map { |rule| {rule.display_name, rule.rhs!.map(&.object_id), rule.original_rule.try(&.object_id)} }
  output = IO::Memory.new
  diagram = Lrama::Diagram.new(io: output, grammar: grammar)
  sections = diagram.linked_sections.map do |section|
    svg = XML.parse(section[:svg], options: XML::ParserOptions::NONET)
    labels = svg.xpath_nodes("//*[local-name()='text']").map(&.content)
    links = svg.xpath_nodes("//*[@href]").map { |node| node["href"] }
    {section[:name], section[:id], labels, links, section[:referenced_by]}
  end
  diagram.render
  html = output.to_s
  ids = html.scan(/\bid="([^"]+)"/).map { |match| match[1] }
  targets = html.scan(/\bhref="#([^"]+)"/).map { |match| match[1] }
  output.clear
  diagram.render
  after = grammar.rules.map { |rule| {rule.display_name, rule.rhs!.map(&.object_id), rule.original_rule.try(&.object_id)} }
  observations << {entry["name"].as_s, sections, targets - ids, html.includes?("<pre"), html.includes?("<script"), before == after, html == output.to_s}.to_json
end

if ARGV.includes?("--receipt")
  raise "Native diagram contract changed" unless observations == File.read_lines("spec/fixtures/linked_diagrams/oracle.jsonl")
  puts({version: 1, tests: [{id: "linked-native", collected: observations.size, executed: observations.size,
                             passed: observations.size, skipped: 0}]}.to_json)
else
  observations.each { |observation| puts observation }
end
