require "json"
require "../../src/lrama"

module VendorTypesObservation
  def self.site(location)
    location.try { |loc| {loc.first_line, loc.first_column, loc.last_line, loc.last_column} }
  end

  def self.tag(value)
    value.try { |token| {token.s_value, site(token.location)} }
  end

  def self.types(grammar)
    grammar.types.map { |type| {type.id.name, type.id.kind.to_s, tag(type.tag), site(type.location)} }
  end

  def self.observe(entry : JSON::Any) : JSON::Any
    value = entry["kind"].as_s == "cli" ? cli(entry) : operation(entry)
    JSON.parse({name: entry["name"], value: value}.to_json)
  end

  def self.operation(entry)
    grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("types.y", entry["text"].as_s))).parse
    return api(grammar, entry) if entry["kind"].as_s == "api"
    before = types(grammar)
    grammar.prepare
    {"ok", before, types(grammar), grammar.symbols.map { |sym| {sym.name, sym.term?, sym.alias_name, sym.token_id, tag(sym.tag)} }}
  rescue error
    {"error", error.is_a?(::ParseError) ? "parse" : "other", error.message}
  end

  def self.api(grammar, entry)
    first = grammar.types.first
    original = grammar.types
    replacement = original.dup
    grammar.types = replacement
    replacement.clear if entry["operation"].as_s.starts_with?("clear")
    token = Lrama::Lexer::Token::Ident.new(s_value: entry["operation"].as_s == "new-name" ? "other" : "start", location: grammar.rule_builders.first.lhs_location)
    begin
      result = grammar.add_type(token, entry["operation"].as_s.ends_with?("untyped") ? nil : first.tag)
      {"ok", types(grammar), result.same?(replacement), grammar.types.same?(replacement), original.first.same?(first), replacement.first?.try { |type| type.tag.try(&.same?(first.tag)) }}
    rescue error
      {"error", error.is_a?(::ParseError) ? "parse" : "other", error.message, types(grammar), grammar.types.same?(replacement)}
    end
  end

  def self.cli(entry)
    folder = "temp/vendor-types"
    Dir.mkdir_p(folder)
    input = "#{folder}/input.y"
    output = "#{folder}/parser.out"
    report = "#{folder}/report.out"
    File.write(input, entry["text"].as_s)
    File.write(output, "existing output\n")
    File.write(report, "existing report\n")
    stdout = IO::Memory.new
    stderr = IO::Memory.new
    status = Lrama::CLI.run(["--define=lr.type=#{entry["mode"].as_s}", "--report=states", "--report-file=#{report}", "-o", output, input], stdout, stderr)
    {status, stdout.to_s, stderr.to_s, File.read(output) != "existing output\n", File.read(report) != "existing report\n"}
  end
end
