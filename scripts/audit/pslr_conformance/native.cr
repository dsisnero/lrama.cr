require "json"
require "../../../src/lrama"

if ARGV == ["--frontend"]
  puts({% if flag?(:use_logos_lexer) %} "logos" {% else %} "default" {% end %})
  exit
end

# Audit projection of the generator's actual length-precedence matrix.
class Lrama::Generator::Crystal
  def audit_length_modes
    lexer_precedence_tables[1]
  end
end

directory = ARGV[0]
mapping = JSON.parse(File.read("#{directory}/mapping.json")).as_h.transform_values(&.as_s)
reverse = mapping.invert
reverse["YYEOF"] = "$end"
begin
  file = Lrama::Lexer::GrammarFile.new("#{directory}/scanner.crg", File.read("#{directory}/scanner.crg"))
  scanner_grammar = Lrama::Crg::Lowerer.new(Lrama::Crg::Parser.new(file).parse, file, {} of String? => String?, false).lower
  file = Lrama::Lexer::GrammarFile.new("#{directory}/grammar.y", File.read("#{directory}/grammar.y"))
  grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(file)).parse
  grammar.define["pslr.canonical"] = "true" if ARGV.includes?("--canonical")
  grammar.lexer_spec = scanner_grammar.lexer_spec
  grammar.prepare
  grammar.validate!
  states = Lrama::States.new(grammar)
  states.compute
  states.compute_pslr
  accepts = states.scanner_accepts.not_nil!
  diagnostics = JSON.build do |json|
    json.object do
      json.field "conflicts" do
        json.array do
          accepts.conflicts.each do |conflict|
            json.array do
              json.array { conflict.shorter.each { |name| json.string(reverse.fetch(name, name)) } }
              json.array { conflict.longer.each { |name| json.string(reverse.fetch(name, name)) } }
              json.number conflict.state_id
              selected = conflict.shorter_token
              selected ? json.string(reverse.fetch(selected, selected)) : json.null
            end
          end
        end
      end
      json.field "tie_candidates" do
        json.array do
          states.lexical_tie_candidates.each do |left, right|
            json.array { [reverse.fetch(left, left), reverse.fetch(right, right)].sort.each { |name| json.string name } }
          end
        end
      end
      json.field "useless" do
        json.array do
          grammar.lexer_spec.not_nil!.lexical_precedences.each_with_index do |entry, index|
            next if accepts.used_precedence_indices.includes?(index)
            json.array do
              json.string reverse.fetch(entry.left, entry.left)
              json.string entry.operator
              json.string reverse.fetch(entry.right, entry.right)
            end
          end
        end
      end
    end
  end
  result = JSON.parse(diagnostics).as_h
  begin
    states.validate!(Lrama::Logger.new(IO::Memory.new))
  rescue ex : Lrama::States::ConflictError
    result["status"] = JSON::Any.new("rejected")
    result["messages"] = JSON::Any.new(ex.message.to_s)
    File.write("#{directory}/result.json", result.to_json)
    exit
  end
  table = Lrama::TableBuilder.new(states, grammar)
  generator = Lrama::Generator::Crystal.new(grammar, table.to_tables, "Parser")
  File.open("#{directory}/parser.cr", "w") { |io| generator.render(io) }
  spec = grammar.lexer_spec.not_nil!
  scanner = Lrama::LexerBuilder.new(spec).build.tables.first
  names = grammar.terms.to_h { |symbol| {symbol.number.not_nil!, reverse.fetch(symbol.name, symbol.name)} }
  acceptable = states.states.map do |state|
    tokens = state.selected_term_transitions.map(&.next_sym)
    state.reduces.each { |reduce| tokens.concat(state.acceptable_reduce_lookahead(reduce)) }
    tokens.reject { |symbol| state.resolved_conflicts.any? { |conflict| conflict.which == :error && conflict.symbol == symbol } }.map { |symbol| names[symbol.number.not_nil!] }.uniq
  end
  serialized = JSON.build do |json|
    json.object do
      json.field "format", "pslr-tables/1"
      json.field "acceptable", acceptable
      json.field "defaults", table.yydefact.map { |rule| rule > 0 ? rule - 1 : nil }
      json.field "reads_token", table.yypact.map { |base| base != table.yypact_ninf }
      json.field "actions" do
        json.array do
          states.states.each do |state|
            json.object do
              names.each do |number, name|
                next if name == "YYerror" || name == "YYUNDEF"
                base = table.yypact[state.id]
                index = base + number
                if base != table.yypact_ninf && index >= 0 && index <= table.yylast && table.yycheck[index] == number
                  action = table.yytable[index]
                  json.field name do
                    json.array do
                      if action == table.yytable_ninf || action == 0
                        json.string "error"
                      elsif action > 0
                        json.string(action == table.yyfinal ? "accept" : "shift")
                        json.number action unless action == table.yyfinal
                      else
                        json.string "reduce"
                        json.number(-action - 1)
                      end
                    end
                  end
                elsif base != table.yypact_ninf && !acceptable[state.id].includes?(name)
                  json.field(name) { json.array { json.string "error" } }
                end
              end
            end
          end
        end
      end
      json.field "gotos" do
        json.array do
          states.states.each do |state|
            json.object { state.nterm_transitions.each { |goto| json.field goto.next_sym.name, goto.to_state.id } }
          end
        end
      end
      json.field "scanner" do
        json.array do
          scanner.transitions.each do |row|
            json.object { row.each_with_index { |target, byte| json.field byte.to_s, target if target >= 0 } }
          end
        end
      end
      json.field "rows" do
        json.array do
          states.states.each do |state|
            json.object do
              accepts.rule_row(state.id, "INITIAL").each_with_index do |rule, scanner_state|
                next if rule < 0
                name = spec.rules[rule].name.not_nil!
                json.field scanner_state.to_s, reverse.fetch(name, name)
              end
            end
          end
        end
      end
      modes = generator.audit_length_modes
      count = spec.rules.size
      json.field "length_precedences" do
        json.array do
          spec.rules.each_with_index do |old_rule, old_index|
            spec.rules.each_with_index do |new_rule, new_index|
              mode = modes[new_index * count + old_index]
              next if mode == -2 || mode == 1
              json.array do
                json.string reverse[old_rule.name.not_nil!]
                json.string reverse[new_rule.name.not_nil!]
              end
            end
          end
        end
      end
    end
  end
  result["tables"] = JSON.parse(serialized)
  result["status"] = JSON::Any.new("ok")
  File.write("#{directory}/result.json", result.to_json)
rescue ex : ParseError
  File.write("#{directory}/result.json", {status: "rejected", messages: ex.message}.to_json)
end
