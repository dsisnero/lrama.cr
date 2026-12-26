require "./spec_helper"

private def lower_polish_crg(text : String, locations : Bool = false) : Lrama::Grammar
  file = Lrama::Lexer::GrammarFile.new("polish.crg", text)
  ast = Lrama::Crg::Parser.new(file).parse
  grammar = Lrama::Crg::Lowerer.new(ast, file, {} of String? => String?, locations).lower
  grammar.prepare
  grammar.validate!
  grammar
end

private def render_polish_parser(text : String, class_name : String = "PolishParser", locations : Bool = false)
  grammar = lower_polish_crg(text, locations)
  states = Lrama::States.new(grammar)
  states.compute
  states.compute_pslr if grammar.pslr_defined?
  table = Lrama::TableBuilder.new(states, grammar)
  source = String.build do |io|
    Lrama::Generator::Crystal.new(grammar, table.to_tables, class_name).render(io)
  end
  {grammar, states, source}
end

describe "Crystal generator polish" do
  it "avoids redundant binding casts and preserves .crg rule line comments" do
    text = <<-CRG
      grammar PolishCasts
        start start
        lr :pslr
        tokens do
          token N : Int32 = /[0-9]+/
        end
        rule start : Int32
          | n: N => n + 1
        end
      end
      CRG
    grammar, _states, source = render_polish_parser(text)
    rule = grammar.rules.find!(&.display_name.starts_with?("start ->"))
    line = rule.lineno || raise "Missing rule line"
    source.should contain("# #{rule.display_name} (line #{line})")
    source.should contain("n = value_stack[stack_base + 0].as(Int32)")
    source.should_not contain(".as(Int32)).as(Int32)")
  end

  it "scans heredocs in fenced actions, converter do-blocks and action references" do
    text = <<-CRG
      grammar PolishHeredoc
        start start
        lr :pslr
        tokens do
          token WORD : String = /[a-z]+/ do |text|
            marker = <<-NOTE
            end
            NOTE
            marker.strip.empty? ? text : text.upcase
          end
        end
        rule start : String
          | w: WORD => <<<
              text = <<-TEXT
              >>>
              @w $1
              TEXT
              text.strip
            >>>
        end
      end
      CRG
    grammar, _states, source = render_polish_parser(text)
    converter = grammar.lexer_spec.try(&.rules.first.try(&.converter_code)).to_s
    converter.should contain("<<-NOTE")
    converter.should contain("text.upcase")
    source.should contain("@w $1")
    source.should contain("text.strip")
    source.should_not contain("location_stack[stack_base")
  end

  it "hides synthetic CRG helpers from reports and diagrams" do
    text = <<-CRG
      grammar PolishSynthetic
        start start
        lr :pslr
        tokens do
          token WORD : String = /[a-z]+/
        end
        rule pair(item) : String
          | a: item, ",", b: item => a + b
        end
        rule start : String
          | items: separated_list(",", WORD), p: pair(WORD) => items.join("|") + p
        end
      end
      CRG
    grammar = lower_polish_crg(text)
    states = Lrama::States.new(grammar)
    states.compute
    states.compute_pslr

    grammar_output = IO::Memory.new
    Lrama::Reporter::Grammar.new(grammar: true).report(grammar_output, states)
    grammar_output.to_s.should_not contain("crg_")

    rules_output = IO::Memory.new
    Lrama::Reporter::Rules.new(rules: true).report(rules_output, states)
    rules_output.to_s.should_not contain("crg_")

    states_output = IO::Memory.new
    Lrama::Reporter::States.new(itemsets: true).report(states_output, states)
    states_output.to_s.should_not contain("crg_")

    diagram = Lrama::Diagram.new(io: IO::Memory.new, grammar: grammar)
    sections = diagram.linked_sections
    sections.map { |section| section[:name] }.any?(&.starts_with?("crg_")).should be_false
    diagram.render.to_s.should_not contain("crg_")
  end

  it "emits layout accumulation support for generated lexers" do
    text = <<-'CRG'
      grammar PolishLayoutText
        start start
        lr :lalr
        tokens do
          layout /[ \t]+/
          token A : String = "a" do |text|
            layout_text + text
          end
        end
        rule start : String
          | a: A => a
        end
      end
      CRG
    _grammar, _states, source = render_polish_parser(text)
    source.should contain("YYLEX_LAYOUT = [1, 0]")
    source.should contain("getter layout_text : String")
    source.should contain("def layout_length : Int32")
  end

  it "requires the Crystal runtime automatically for .crg grammars" do
    text = <<-CRG
      grammar PolishRuntime
        start start
        lr :lalr
        tokens do
          token A : String = "a"
        end
        rule start : String
          | A => "a"
        end
      end
      CRG
    grammar, _states, source = render_polish_parser(text)
    grammar.define["native.require"].should eq("lrama/runtime")
    source.lstrip.starts_with?("require \"lrama/runtime\"").should be_true
  end

  it "supports alternative precedence annotations and custom error_token declarations" do
    text = <<-CRG
      grammar PolishAltPrec
        start start
        lr :ielr
        tokens do
          token NUM : Int32 = /[0-9]+/
          token MINUS : String = "-"
          token CARET : String = "^"
          token TEXT : String = /[a-z]+/
          error_token TEXT => "repaired"
          error_token NUM => 1
        end
        precedence do
          precedence :UMINUS
          right CARET
        end
        rule expr : Int32
          | n: NUM => n
          | @[precedence(:UMINUS)] MINUS, e: expr => -e
          | l: expr, CARET, r: expr => l ** r
        end
        rule start : Int32
          | e: expr => e
        end
      end
      CRG
    grammar, _states, source = render_polish_parser(text)
    expr_rules = grammar.rules.select(&.display_name.starts_with?("expr ->"))
    unary = expr_rules.find!(&.display_name.includes?("MINUS")) || raise "Missing unary expr"
    binary = expr_rules.find!(&.display_name.includes?("CARET")) || raise "Missing caret expr"
    unary.precedence_sym.try(&.name).to_s.should contain("Uminus")
    binary.precedence_sym.try(&.name).should eq("CARET")
    text_rule = grammar.find_symbol_by_s_value!("TEXT")
    text_rule.error_token.should_not be_nil
    num_rule = grammar.find_symbol_by_s_value!("NUM")
    num_rule.error_token.should_not be_nil
    source.should contain("value = \"repaired\";")
    source.should contain("value = 1;")
  end

  it "marks nonprimitive typed tokens without repair values as unsupported for repair insertion" do
    text = <<-CRG
      grammar PolishRepair
        start start
        lr :pslr
        tokens do
          token OBJ : Box = /o/ do |text|
            Box.new(text)
          end
          token NUM : Int32 = /[0-9]+/
        end
        rule start : Box
          | o: OBJ => o
          | n: NUM => Box.new(n.to_s)
        end
      end
      CRG
    grammar, _states, source = render_polish_parser(text)
    obj = grammar.find_symbol_by_s_value!("OBJ").number || raise "Missing OBJ"
    source.should contain("protected def repair_supported?(sym : Int32) : Bool")
    source.should contain("when #{obj} then false")
    source.should_not contain("when #{obj} then\n        value =")
  end
end
