require "../../spec/support/table_actions"

# Compare complete raw layouts with the ordinary pre-pruning vendor oracle.
if ARGV.first? == "--render"
  path = ARGV[1]
  File.open(path, "w") do |output|
    output.puts "require \"json\""
    runtime_path = Path[File.expand_path("../../src/lrama/runtime.cr", __DIR__)]
    runtime_require = runtime_path.relative_to(Path[File.expand_path(path)].parent).to_s
    runtime_require = "./#{runtime_require}" unless runtime_require.starts_with?(".")
    output.puts "require #{runtime_require.inspect}"
    output.puts <<-'CRYSTAL'
class ActionTableInput
  include Lrama::Runtime::Lexer
  @characters : Array(Char)
  @position = 0
  def initialize(text : String, @tokens : Hash(Char, Int32), @eof : Int32, @undefined : Int32)
    @characters = text.chars
  end
  def next_token : Lrama::Runtime::Token
    character = @characters[@position]?
    @position += 1
    Lrama::Runtime::Token.new(character ? @tokens[character]? || @undefined : @eof)
  end
end
CRYSTAL
    index = 0
    TableActions::CASES.each do |entry|
      ["lalr", "ielr"].each do |mode|
        [false, true].each do |shuffled|
          grammar, _, table = TableActions.build(entry, mode, shuffled, keep_unreachable: true)
          name = "ActionTableParser#{index}"
          Lrama::Generator::Crystal.new(grammar, table.to_tables, class_name: name).render(output)
          tokens = {} of Char => Int32
          grammar.terms.each do |term|
            next unless term.name.starts_with?("'") && term.name.size == 3
            tokens[term.name[1]] = term.number || raise "Missing number"
          end
          token_literal = tokens.empty? ? "{} of Char => Int32" : tokens.inspect
          eof = grammar.eof_symbol!.number || raise "Missing EOF"
          undefined = grammar.undef_symbol!.number || raise "Missing undef"
          entry["inputs"].as_a.each do |input|
            output.puts "puts [#{entry["name"].as_s.inspect}, #{mode.inspect}, #{shuffled}, #{input[0].as_s.inspect}, #{name}.new.parse(ActionTableInput.new(#{input[0].as_s.inspect}, #{token_literal}, #{eof}, #{undefined})) == 0].to_json"
          end
          index += 1
        end
      end
    end
  end
  exit
end

TableActions::CASES.each do |entry|
  ["lalr", "ielr"].each do |mode|
    [false, true].each do |shuffled|
      grammar, states, table = TableActions.build(entry, mode, shuffled, keep_unreachable: true)
      inputs = entry["inputs"].as_a.map { |input| [input[0].as_s, TableActions.accepts?(grammar, table, input[0].as_s)] }
      puts [entry["name"].as_s, mode, shuffled,
            states.states.map { |state| [state.id, grammar.terms.map { |term| TableActions.action(table, state.id, term.number || raise "Missing number") }] },
            states.states.map { |state| [state.id, states.nterms.map_with_index { |_, sequence| TableActions.goto_state(table, state.id, sequence) }] },
            [table.yypact, table.yypgoto, table.yydefact, table.yydefgoto, table.yytable, table.yycheck, table.yyr1, table.yyr2, table.yylast, table.yypact_ninf, table.yytable_ninf, table.yyfinal],
            states.states.map { |state| [state.id, state.reduces.map { |reduce| [reduce.rule.id, reduce.look_ahead.try(&.map(&.number)), reduce.selected_look_ahead.map(&.number)] }] }, inputs].to_json
    end
  end
end
