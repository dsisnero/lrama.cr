require "json"
require "stringio"
source = ARGV[0] ? File.expand_path(ARGV[0]) : File.expand_path("../../lrama", __dir__)
require File.join(source, "lib/lrama")

module TokenRedeclarationCases
  class Logger < Lrama::Logger
    attr_reader :messages
    def initialize(output)
      super
      @messages = []
    end
    def warn(message)
      messages << message
      super
    end
  end
  def self.build(text)
    grammar = Lrama::Parser.new(text, "redeclarations.y").parse
    grammar.prepare
    grammar.validate!
    states = Lrama::States.new(grammar, Lrama::Tracer.new(StringIO.new))
    states.compute
    [grammar, states]
  end
  def self.snapshot(grammar)
    grammar.terms.map { |term| [term.name, term.number, term.token_id, term.alias_name] }
  end
end

JSON.parse(File.read("spec/fixtures/token_redeclarations/cases.json")).each do |entry|
  grammar, _ = TokenRedeclarationCases.build("#{entry['declarations']}\n%%\nstart: #{entry['start']};\n")
  before = TokenRedeclarationCases.snapshot(grammar)
  output = StringIO.new
  logger = TokenRedeclarationCases::Logger.new(output)
  warning = Lrama::Warnings::TokenRedeclarations.new(logger)
  warning.warn(grammar)
  messages = logger.messages.dup
  first_output = output.string.dup
  warning.warn(grammar)
  nodes = grammar.nodes.grep(Lrama::Grammar::Node::TokenDecl).flat_map(&:tokens).map do |token|
    location = token.location
    [token.id.s_value, token.alias_name, location.first_line, location.first_column, location.last_line, location.last_column]
  end
  puts ["direct", entry["name"], messages, first_output, nodes, before,
        logger.messages == messages + messages, TokenRedeclarationCases.snapshot(grammar) == before].to_json
end

[false, true].each do |enabled|
  [false, true].each do |conflict|
    rhs = conflict ? "start start | PLUS" : "PLUS"
    grammar, states = TokenRedeclarationCases.build("%token PLUS\n%token PLUS\n%%\nstart: #{rhs};\n")
    output = StringIO.new
    logger = TokenRedeclarationCases::Logger.new(output)
    Lrama::Warnings.new(logger, enabled).warn(grammar, states)
    puts ["dispatch", enabled, conflict, logger.messages, output.string].to_json
  end
end
