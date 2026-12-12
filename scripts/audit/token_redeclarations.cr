require "../../spec/support/token_redeclarations"

JSON.parse(File.read("spec/fixtures/token_redeclarations/cases.json")).as_a.each do |entry|
  grammar, _ = TokenRedeclarationCases.build(TokenRedeclarationCases.text(entry))
  before = TokenRedeclarationCases.snapshot(grammar)
  output = IO::Memory.new
  logger = TokenRedeclarationCases::Logger.new(output)
  warning = Lrama::Warnings::TokenRedeclarations.new(logger)
  warning.warn(grammar)
  messages = logger.messages.dup
  first_output = output.to_s.dup
  warning.warn(grammar)
  nodes = grammar.nodes.select(Lrama::Grammar::Node::TokenDecl).flat_map(&.tokens).map do |token|
    location = token.location
    [token.id.s_value, token.alias_name, location.first_line, location.first_column, location.last_line, location.last_column]
  end
  puts ["direct", entry["name"].as_s, messages, first_output, nodes, before,
        logger.messages == messages + messages, TokenRedeclarationCases.snapshot(grammar) == before].to_json
end

[false, true].each do |enabled|
  [false, true].each do |conflict|
    rhs = conflict ? "start start | PLUS" : "PLUS"
    grammar, states = TokenRedeclarationCases.build("%token PLUS\n%token PLUS\n%%\nstart: #{rhs};\n")
    output = IO::Memory.new
    logger = TokenRedeclarationCases::Logger.new(output)
    Lrama::Warnings.new(logger, enabled).warn(grammar, states)
    puts ["dispatch", enabled, conflict, logger.messages, output.to_s].to_json
  end
end
