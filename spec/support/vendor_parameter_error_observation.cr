require "json"
require "../../src/lrama"

module VendorParameterErrorObservation
  FOLDER = "temp/vendor-parameter-errors"

  def self.observe(entry : JSON::Any) : JSON::Any
    value = entry["kind"].as_s == "cli" ? cli(entry) : resolver(entry)
    JSON.parse({name: entry["name"], value: value}.to_json)
  end

  def self.cli(entry)
    Dir.mkdir_p(FOLDER)
    input = "#{FOLDER}/input.y"
    output = "#{FOLDER}/parser.out"
    report = "#{FOLDER}/report.out"
    File.write(input, entry["text"].as_s)
    File.write(output, "existing output\n")
    File.write(report, "existing report\n")
    stdout = IO::Memory.new
    stderr = IO::Memory.new
    status = Lrama::CLI.run(["--define=lr.type=#{entry["mode"].as_s}", "--report=states", "--report-file=#{report}", "-o", output, input], stdout, stderr)
    {status, stdout.to_s, stderr.to_s, File.read(output) != "existing output\n", File.read(report) != "existing report\n"}
  end

  def self.resolver(entry)
    grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("definitions.y", entry["text"].as_s))).parse
    names = entry["args"].as_a.map(&.as_s)
    query = "#{entry["call"].as_s}(#{names.join(',')})"
    file = Lrama::Lexer::GrammarFile.new("resolver-query.y", query)
    location = Lrama::Lexer::Location.new(file, 1, 0, 1, query.size)
    args = names.map do |name|
      Lrama::Grammar::Node::RuleRhs.symbol(Lrama::Lexer::Token::Ident.new(name, location)).as(Lrama::Grammar::Node::RuleRhs::Value)
    end
    node = Lrama::Grammar::Node::RuleRhs::InstantiateRule.new(name: entry["call"].as_s, args: args, location: location)
    begin
      selected = grammar.parameterized_resolver.find_rule(node)
      {selected: grammar.parameterized_resolver.rules.index(&.same?(selected))}
    rescue ex
      message = ex.message || ""
      raise ex unless message.includes?("Parameterized rule does not exist.") || message.includes?("Invalid number of arguments.")
      {error: message}
    end
  end
end
