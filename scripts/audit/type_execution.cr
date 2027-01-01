require "json"
require "../../src/lrama"

File.open(ARGV[0], "w") do |output|
  output.puts "require \"../../src/lrama/runtime\""
  JSON.parse(File.read("spec/fixtures/type_registry/execution.json")).as_a.each_with_index do |entry, index|
    grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("execution.y", entry["native"].as_s))).parse
    if entry["mode"].as_s == "reverse"
      grammar.types.map_with_index! do |type, index|
        index >= 2 ? Lrama::Grammar::Type.new(id: Lrama::Grammar::Symbol::Id.new(name: grammar.types[index - 2].id.name, kind: type.id.kind), tag: type.tag, location: type.location) : type
      end
    end
    original = grammar.types
    tag = grammar.find_symbol_by_s_value!("NUM").tag
    if entry["mode"].as_s == "reverse"
      grammar.types = original.reverse
    elsif entry["mode"].as_s == "clear-append"
      grammar.types = [] of Lrama::Grammar::Type
      original.each do |type|
        location = type.tag.try(&.location) || raise "Missing tag location"
        grammar.types << Lrama::Grammar::Type.new(id: Lrama::Grammar::Symbol::Id.from_token(Lrama::Lexer::Token::Ident.new(type.id.name, location)), tag: tag)
      end
    else
      grammar.types = original.map { |type| Lrama::Grammar::Type.new(id: type.id, tag: tag) }
    end
    grammar.prepare
    grammar.validate!
    states = Lrama::States.new(grammar)
    states.compute
    name = "TypeExecution#{index}"
    Lrama::Generator::Crystal.new(grammar, Lrama::TableBuilder.new(states, grammar).to_tables, name).render(output)
    output.puts "puts #{entry["mode"].as_s.inspect}"
    output.puts "puts \"status=\" + #{name}.new.parse(#{name}Lexer.new(#{entry["input"].as_s.inspect})).to_s"
  end
end
