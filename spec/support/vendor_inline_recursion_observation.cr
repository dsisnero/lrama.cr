require "json"
require "../../src/lrama"

module VendorInlineRecursionObservation
  def self.observe(entry : JSON::Any) : JSON::Any
    value = if entry["kind"].as_s == "cli"
              cli(entry)
            else
              path = entry["kind"].as_s == "injected" ? "target.y" : "recursion.y"
              grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new(path, entry["text"].as_s))).parse
              if entry["kind"].as_s == "injected"
                donor = Lrama::GrammarParser.new(Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("donor.y", entry["donor"].as_s))).parse
                grammar.parameterized_resolver.rules = donor.parameterized_rules
              end
              if entry["kind"].as_s == "validator"
                {operation(grammar, entry), operation(grammar, entry)}
              else
                operation(grammar, entry)
              end
            end
    JSON.parse({name: entry["name"], value: value}.to_json)
  end

  def self.operation(grammar, entry)
    if entry["kind"].as_s == "validator"
      start = grammar.nodes.select(Lrama::Grammar::Node::StartDecl).first?.try(&.id)
      Lrama::Grammar::Inline::Validator.new(grammar.parameterized_resolver, start).validate!(no_inline: entry["no_inline"].as_bool)
      {"ok"}
    else
      grammar.prepare
      {"ok", grammar.rules.map { |rule| {(rule.lhs || raise "Missing LHS").name, rule.rhs!.map(&.name)} }}
    end
  rescue error
    category = case error
               when Lrama::Grammar::Inline::Validator::RecursiveInlineError   then "recursive"
               when Lrama::Grammar::Inline::Validator::StartSymbolInlineError then "start"
               else                                                                "other"
               end
    {"error", category, error.message}
  end

  def self.cli(entry)
    folder = "temp/vendor-inline-recursion"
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
