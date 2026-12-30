require "./conflict_counts"

module TableActions
  CASES = JSON.parse(File.read("spec/fixtures/table_actions/cases.json")).as_a

  def self.build(entry : JSON::Any, mode : String, shuffled : Bool, keep_unreachable : Bool = false)
    text = entry["text"].as_s
    text = text.sub("%%", "%define lr.keep-unreachable-state true\n%%") if keep_unreachable
    grammar, states = ConflictCountCases.build(text, mode)
    states.states.each(&.reduces.reverse!) if shuffled
    {grammar, states, Lrama::TableBuilder.new(states, grammar)}
  end

  def self.action(table : Lrama::TableBuilder, state : Int32, token : Int32) : Int32
    base = table.yypact[state]
    index = base + token
    if base != table.yypact_ninf && index >= 0 && index <= table.yylast && table.yycheck[index]? == token
      value = table.yytable[index]
      return value == table.yytable_ninf ? 0 : value
    end
    -table.yydefact[state]
  end

  def self.goto_state(table : Lrama::TableBuilder, state : Int32, sequence : Int32) : Int32
    index = table.yypgoto[sequence] + state
    if index >= 0 && index <= table.yylast && table.yycheck[index]? == state
      table.yytable[index]
    else
      table.yydefgoto[sequence]
    end
  end

  def self.accepts?(grammar : Lrama::Grammar, table : Lrama::TableBuilder, text : String) : Bool
    numbers = text.chars.map do |character|
      token = grammar.terms.find { |term| term.name == "'#{character}'" } || grammar.undef_symbol!
      token.number || raise "Missing token number"
    end
    numbers << (grammar.eof_symbol!.number || raise "Missing EOF")
    stack = [0]
    offset = 0
    10_000.times do
      return true if stack.last == table.yyfinal
      token = numbers[offset]? || numbers.last
      value = action(table, stack.last, token)
      return false if value == 0
      if value > 0
        stack << value
        offset += 1
      else
        rule = -value
        table.yyr2[rule].times { stack.pop }
        stack << goto_state(table, stack.last, table.yyr1[rule] - table.yyntokens)
      end
    end
    raise "Table simulation exceeded step bound"
  end
end
