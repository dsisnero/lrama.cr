require "./spec_helper"

private def build_grammar(text : String)
  grammar_file = Lrama::Lexer::GrammarFile.new("diagram.y", text)
  grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(grammar_file)).parse
  grammar.prepare
  grammar
end

describe Lrama::Diagram do
  it "renders HTML with rule headers" do
    grammar = build_grammar([
      "%token ID",
      "%%",
      "start: ID ;",
      "%%",
      "",
    ].join("\n"))

    output = IO::Memory.new
    Lrama::Diagram.render(io: output, grammar: grammar)

    html = output.to_s
    html.includes?("<h2").should be_true
    html.includes?("start").should be_true
    html.includes?("ID").should be_true
  end
end

describe Lrama::Diagram do
  it "groups alternatives, links nonterminals and deduplicates reverse references" do
    grammar = build_grammar("%token ID\n%%\nstart: value value | ID; value: ID | %empty; unused: ID;\n")
    sections = Lrama::Diagram.new(io: IO::Memory.new, grammar: grammar).linked_sections
    sections.map { |section| section[:name] }.should eq(["$accept", "start", "value", "unused"])
    sections.map { |section| section[:id] }.should eq(["rule-accept", "rule-start", "rule-value", "rule-unused"])
    value = sections.find { |section| section[:name] == "value" } || raise "Missing value"
    value[:referenced_by].should eq(["start"])
    sections[1][:svg].scan("href=\"#rule-value\"").size.should eq(2)
    sections.last[:referenced_by].should be_empty
  end

  it "hides midrule symbols and productions without changing the grammar" do
    grammar = build_grammar("%token ID\n%%\nstart: { setup(); } value { check(); } empty | actions; value: ID; empty: %empty; actions: { setup(); } { finish(); };\n")
    before = grammar.rules.map { |rule| {rule.display_name, rule.rhs!.dup, rule.original_rule} }
    output = IO::Memory.new
    diagram = Lrama::Diagram.new(io: output, grammar: grammar)
    sections = diagram.linked_sections
    sections.map { |section| section[:name] }.should eq(["$accept", "start", "value", "empty", "actions"])
    actions = sections.last
    actions[:svg].includes?("<text").should be_false
    diagram.render
    output.to_s.includes?("<pre").should be_false
    output.to_s.includes?("<script").should be_false
    grammar.rules.select(&.original_rule).each do |rule|
      output.to_s.includes?(rule.lhs.try(&.name) || raise "Missing LHS").should be_false
    end
    grammar.rules.map { |rule| {rule.display_name, rule.rhs!.dup, rule.original_rule} }.should eq(before)
  end

  it "escapes labels, keeps unknown nonterminals unlinked and disambiguates anchors" do
    names = ["<rule & \"name\">", "rule name", "missing"]
    symbols = names.map do |name|
      Lrama::Grammar::Symbol.new(id: Lrama::Grammar::Symbol::Id.new(name: name, kind: :ident), term: false)
    end
    grammar = Lrama::Grammar.new
    grammar.rules << Lrama::Grammar::Rule.new(lhs: symbols[0], rhs: [symbols[0], symbols[2]])
    grammar.rules << Lrama::Grammar::Rule.new(lhs: symbols[1], rhs: [] of Lrama::Grammar::Symbol)
    output = IO::Memory.new
    diagram = Lrama::Diagram.new(io: output, grammar: grammar)
    sections = diagram.linked_sections
    sections.map { |section| section[:id] }.should eq(["rule-rule-name", "rule-rule-name-2"])
    sections.first[:svg].scan("href=").size.should eq(1)
    diagram.render
    output.to_s.includes?(names.first).should be_false
    output.to_s.includes?("&lt;rule &amp;").should be_true
  end
end

describe Lrama::Diagram do
  it "keeps anchors globally unique when names collide with generated suffixes" do
    grammar = Lrama::Grammar.new
    ["a", "a!", "a-2"].each do |name|
      symbol = Lrama::Grammar::Symbol.new(id: Lrama::Grammar::Symbol::Id.new(name: name, kind: :ident), term: false)
      grammar.rules << Lrama::Grammar::Rule.new(lhs: symbol, rhs: [symbol])
    end
    sections = Lrama::Diagram.new(io: IO::Memory.new, grammar: grammar).linked_sections
    sections.map { |section| section[:id] }.should eq(["rule-a", "rule-a-2", "rule-a-2-2"])
    sections.each do |section|
      section[:svg].includes?("href=\"##{section[:id]}\"").should be_true
    end
  end

  it "emits accessible, parseable SVG with rails for empty alternatives" do
    grammar = build_grammar("%token ID\n%%\nstart: ID | %empty;\n")
    Lrama::Diagram.new(io: IO::Memory.new, grammar: grammar).linked_sections.each do |section|
      svg = XML.parse(section[:svg], options: XML::ParserOptions::NONET)
      root = svg.root || raise "Missing SVG"
      root.name.should eq("svg")
      root["role"].should eq("img")
      svg.xpath_nodes("//*[local-name()='title']").first.content.should eq("#{section[:name]} syntax diagram")
      svg.xpath_nodes("//*[local-name()='path']").should_not be_empty
    end
  end
end
