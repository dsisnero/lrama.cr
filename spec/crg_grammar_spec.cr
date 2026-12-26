require "./spec_helper"

private def parse_crg(text : String) : Lrama::Crg::GrammarDecl
  file = Lrama::Lexer::GrammarFile.new("test.crg", text)
  Lrama::Crg::Parser.new(file).parse
end

private def lower_crg(text : String, locations : Bool = false) : Lrama::Grammar
  file = Lrama::Lexer::GrammarFile.new("test.crg", text)
  ast = Lrama::Crg::Parser.new(file).parse
  grammar = Lrama::Crg::Lowerer.new(ast, file, {} of String? => String?, locations).lower
  grammar.prepare
  grammar.validate!
  grammar
end

private def sample_crg : String
  <<-'CRG'
    grammar Demo
      start doc
      locations
      lr :ielr
      expect 0

      require "lrama/runtime"

      tokens do
        skip /[ \t\r\n]+/
        token INT : Int32 = /[0-9]+/ do |text|
          text.to_i32
        end
        token WORD : String = /[a-z]+/
        keywords case_insensitive: BEGIN
      end

      precedence do
        left "+"
        precedence :unary
      end

      params do
        common context : Array(Int32)
        parse prefix : String
      end

      hooks do
        after_shift :track_shift
      end

      initial do
        context << 1
      end

      rule doc : Array(String)
        | items: separated_list(",", WORD) => items
      end

      rule item : String
        | w: WORD => w + @w.inspect
        | n: INT => <<<
            value = n + 1
            value.to_s
          >>>
      end

      @[inline]
      rule wrapped : String
        | w: WORD => w
      end
    end
    CRG
end

describe Lrama::Crg::Parser do
  it "parses the Crystal grammar DSL" do
    ast = parse_crg(sample_crg)
    ast.name.should eq("Demo")
    ast.start_symbol.should eq("doc")
    ast.locations?.should be_true
    ast.lr_type.should eq("ielr")
    ast.expect.should eq(0)
    ast.requires.map(&.first).should eq(["lrama/runtime"])

    tokens = ast.tokens
    tokens.size.should eq(4)
    skip_decl = tokens[0].as(Lrama::Crg::SkipDecl)
    skip_decl.pattern.kind.should eq(:regex)
    token_decl = tokens[1].as(Lrama::Crg::TokenDecl)
    token_decl.name.should eq("INT")
    token_decl.type_name.should eq("Int32")
    token_decl.converter.try(&.param).should eq("text")
    token_decl.converter.try(&.code).should eq("text.to_i32")
    keyword_decl = tokens[3].as(Lrama::Crg::KeywordDecl)
    keyword_decl.names.should eq(["BEGIN"])
    keyword_decl.case_insensitive?.should be_true

    ast.precedences.size.should eq(2)
    ast.precedences[1].kind.should eq(:named)
    ast.precedences[1].name.should eq("unary")

    ast.params.map { |param| {param.kind, param.declaration} }.should eq([
      {:common, "context : Array(Int32)"},
      {:parse, "prefix : String"},
    ])
    ast.hooks.first.kind.should eq(:after_shift)
    ast.initial_action.try(&.code).should eq("context << 1")

    doc = ast.rules.find! { |rule| rule.name == "doc" }
    alt = doc.alternatives.first
    binding = alt.elements.first.as(Lrama::Crg::BoundElement)
    binding.name.should eq("items")
    call = binding.element.as(Lrama::Crg::CallElement)
    call.name.should eq("separated_list")
    call.args.size.should eq(2)

    item = ast.rules.find! { |rule| rule.name == "item" }
    fenced = item.alternatives[1]
    fenced.action.try(&.fenced?).should be_true
    fenced.action.try(&.code).to_s.should contain("value = n + 1")
    ast.rules.find! { |rule| rule.name == "wrapped" }.inline?.should be_true
  end

  it "reports source locations for syntax errors" do
    ex = expect_raises(ParseError, "expected") { parse_crg("grammar Bad\n  rule x String\nend\n") }
    ex.message.to_s.should contain("test.crg")
  end

  it "parses PSLR lexical declarations, symbol sets and layout aliases" do
    text = <<-'CRG'
      grammar Lexical
        tokens do
          token A : String = /a/
          token B : String = /b/
          token C : String = /c/
          symbol_set AB = A, B
          lex_prec A <~ B
          lex_prec A << C
          lex_tie A, AB
          lex_no_tie B, C
          layout /[ \t]+/
        end
        rule start : String
          | a: A => a
        end
      end
      CRG
    ast = parse_crg(text)
    ast.symbol_sets.map { |set| {set.name, set.names} }.should eq([{"AB", ["A", "B"]}])
    ast.lex_precs.map { |decl| {decl.left, decl.operator, decl.right} }.should eq([
      {"A", "<~", "B"},
      {"A", "<<", "C"},
    ])
    ast.lex_ties.map { |decl| {decl.left, decl.right} }.should eq([{"A", "AB"}])
    ast.lex_no_ties.map { |decl| {decl.left, decl.right} }.should eq([{"B", "C"}])
    layout = ast.tokens.find! { |entry| entry.is_a?(Lrama::Crg::SkipDecl) && entry.as(Lrama::Crg::SkipDecl).layout? }
    layout.as(Lrama::Crg::SkipDecl).layout?.should be_true
  end

  it "parses all PSLR lexical precedence operators" do
    operators = ["<~", "<-", "-~", "<<", "-<", "<s", "-s"]
    lines = operators.each_with_index.map do |operator, index|
      "    lex_prec A #{operator} T#{index}"
    end
    text = String.build do |io|
      io.puts "grammar Operators"
      io.puts "  tokens do"
      io << "    token A : String = /a/\n"
      operators.each_with_index do |_, index|
        io << "    token T#{index} : String = /t#{index}/\n"
      end
      lines.each { |line| io << line << '\n' }
      io << "  end\n"
      io << "  rule start : String\n"
      io << "    | a: A => a\n"
      io << "  end\n"
      io << "end\n"
    end
    ast = parse_crg(text)
    ast.lex_precs.map(&.operator).should eq(operators)
  end

  it "reports invalid PSLR lexical declaration syntax with source location" do
    ex = expect_raises(ParseError, "lexical precedence operator") do
      parse_crg("grammar Bad\n  tokens do\n    token A : String = /a/\n    lex_prec A = B\n  end\nend\n")
    end
    ex.message.to_s.should contain("test.crg:4")
  end
end

describe Lrama::Crg::Lowerer do
  it "lowers tokens, lexer rules, rules, bindings and EBNF helpers" do
    grammar = lower_crg(sample_crg)

    grammar.start_symbol.should eq("doc")
    grammar.locations?.should be_true
    grammar.ielr_defined?.should be_true
    grammar.expect.should eq(0)
    grammar.lex_params.map(&.strip).should eq(["context : Array(Int32)"])
    grammar.parse_params.map(&.strip).should eq(["context : Array(Int32)", "prefix : String"])
    grammar.prologue.to_s.should contain("require \"lrama/runtime\"")

    lexer = grammar.lexer_spec || raise "Missing lexer spec"
    lexer.rules.any? { |rule| rule.name == "INT" && rule.converter_code == "text.to_i32" }.should be_true
    lexer.rules.any? { |rule| rule.name == "BEGIN" && rule.value_kind == Lrama::LexerSpec::ValueKind::String }.should be_true
    lexer.rules.any?(&.skip?).should be_true

    grammar.find_symbol_by_s_value!("INT").tag.try(&.member).should eq("Int32")
    grammar.find_symbol_by_s_value!("WORD").tag.try(&.member).should eq("String")

    doc_rule = grammar.rules.find!(&.display_name.starts_with?("doc ->"))
    doc_code = doc_rule.token_code.try(&.s_value).to_s
    doc_code.should contain("items = ($1).as(Array(String))")
    doc_code.should contain("items")

    item_rules = grammar.rules.select(&.display_name.starts_with?("item ->"))
    location_rule = item_rules.find!(&.display_name.includes?("WORD"))
    location_code = location_rule.token_code.try(&.s_value).to_s
    location_code.should contain("w = ($1).as(String)")
    location_code.should contain("@1")

    fenced_rule = item_rules.find!(&.display_name.includes?("INT"))
    fenced_code = fenced_rule.token_code.try(&.s_value).to_s
    fenced_code.should contain("value = n + 1")

    grammar.rules.any? { |rule| rule.display_name.includes?("crg_sep_list") || rule.lhs.try(&.name).try(&.starts_with?("crg_sep_list")) }.should be_true
    grammar.find_symbol_by_s_value!("BEGIN").tag.try(&.member).should eq("String")
    grammar.parameterized_rules.any? { |rule| rule.name == "wrapped" && rule.inline? }.should be_true
  end

  it "lowers parameterized rules to concrete instantiations" do
    text = <<-CRG
      grammar Params
        start start
        tokens do
          token WORD : String = /[a-z]+/
          token NUM : Int32 = /[0-9]+/
        end
        rule pair(item) : String
          | a: item, "-", b: item => a.to_s + "/" + b.to_s
        end
        rule start : String
          | p: pair(WORD), ":", q: pair(NUM) => p + "|" + q
        end
      end
      CRG
    grammar = lower_crg(text)
    grammar.parameterized_rules.should be_empty
    instantiations = grammar.rules.select { |rule| rule.lhs.try(&.name).try(&.starts_with?("crg_inst_pair")) }
    instantiations.size.should eq(2)
    instantiations.map { |rule| rule.lhs.try(&.name) }.uniq!.size.should eq(2)
  end

  it "lowers lexer states and state-filtered token rules" do
    text = <<-'CRG'
      grammar States
        start start
        tokens do
          skip /[ \t\r\n]+/
          state STRING
          token OPEN : String = /"/ in: INITIAL do |text|
            self.begin(STATE_STRING)
            text
          end
          token CONTENT : String = /[a-z ]+/ in: STRING
          token CLOSE : String = /"/ in: STRING do |text|
            self.begin(STATE_INITIAL)
            text
          end
        end
        rule start : String
          | OPEN, content: CONTENT, CLOSE => content
        end
      end
      CRG
    grammar = lower_crg(text)
    lexer = grammar.lexer_spec || raise "Missing lexer spec"
    lexer.states.should eq(["INITIAL", "STRING"])
    content = lexer.rules.find! { |rule| rule.name == "CONTENT" }
    content.states.should eq(["STRING"])
    open = lexer.rules.find! { |rule| rule.name == "OPEN" }
    open.states.should eq(["INITIAL"])
    open.converter_code.to_s.should contain("self.begin(STATE_STRING)")
  end

  it "resolves regex fragments in token patterns" do
    text = <<-'CRG'
      grammar Fragments
        start start
        tokens do
          skip /[ \t\r\n]+/
          fragment DIGIT = /[0-9]/
          token NUM : Int32 = /{DIGIT}+/ do |text|
            text.to_i32
          end
        end
        rule start : Int32
          | n: NUM => n
        end
      end
      CRG
    grammar = lower_crg(text)
    lexer = grammar.lexer_spec || raise "Missing lexer spec"
    rule = lexer.rules.find! { |candidate| candidate.name == "NUM" }
    rule.pattern_source.should eq("([0-9])+")
  end

  it "substitutes type parameters for generic rules" do
    text = <<-CRG
      grammar Generics
        start start
        tokens do
          token WORD : String = /[a-z]+/
          token NUM : Int32 = /[0-9]+/
        end
        rule wrap<T>(item : T) : Array(T)
          | x: item => [x]
        end
        rule start : String
          | a: wrap(WORD), b: wrap(NUM) => a.size.to_s + ":" + b.size.to_s
        end
      end
      CRG
    grammar = lower_crg(text)
    start_rule = grammar.rules.find!(&.lhs.try(&.name).==("start"))
    code = start_rule.token_code.try(&.s_value).to_s
    code.should contain("Array(String)")
    code.should contain("Array(Int32)")
  end

  it "lowers structured token patterns and PSLR lexical relations" do
    text = <<-'CRG'
      grammar Lexical
        start start
        tokens do
          skip /[ \t]+/
          layout /[\r\n]+/
          token A : String = /a/
          token B : Int32 = /[0-9]+/ do |text|
            text.to_i32
          end
          token PLUS : String = "+"
          symbol_set AB = A, B
          lex_prec A <~ B
          lex_prec A << PLUS
          lex_tie A, AB
          lex_no_tie A, PLUS
        end
        rule start : String
          | a: A => a
        end
      end
      CRG
    grammar = lower_crg(text)
    lexer = grammar.lexer_spec || raise "Missing lexer spec"
    patterns = lexer.token_patterns

    skip = patterns.find!(&.skip?)
    skip.kind.should eq(:skip)
    skip.name.should be_nil
    skip.pattern.should be_a(Lrama::LexerSpec::RegexAst)
    skip.states.should eq(["INITIAL"])

    layout = patterns.find!(&.layout?)
    layout.kind.should eq(:layout)
    layout.name.should be_nil
    layout.priority.should be > skip.priority

    token_a = patterns.find! { |pattern| pattern.name == "A" }
    token_a.kind.should eq(:token)
    token_a.value_type.should eq("String")
    token_a.pattern_source.should eq("a")
    token_a.literal.should be_nil
    token_a.states.should eq(["INITIAL"])
    token_a.priority.should be > layout.priority

    token_b = patterns.find! { |pattern| pattern.name == "B" }
    token_b.value_type.should eq("Int32")
    token_b.value_kind.should eq(Lrama::LexerSpec::ValueKind::None)
    token_b.converter_param.should eq("text")
    token_b.converter_code.should eq("text.to_i32")

    literal = patterns.find! { |pattern| pattern.name == "PLUS" }
    literal.literal.should eq("+")
    literal.literal?.should be_true
    literal.pattern_source.should eq("\"+\"")
    literal.value_type.should eq("String")

    rules = lexer.rules
    rules.any?(&.layout?).should be_true
    rules.find!(&.layout?).skip?.should be_true
    rules.map(&.token_pattern).should eq(patterns)

    lexer.symbol_sets["AB"].should eq(["A", "B"])
    precedences = lexer.lexical_precedences
    precedences.size.should eq(2)
    identity = precedences.find! { |entry| entry.left == "A" && entry.right == "B" }
    identity.operator.should eq("<~")
    identity.identity?.should be_true
    identity.length_mode.should eq(:longest)
    plus = precedences.find! { |entry| entry.left == "A" && entry.right == "PLUS" }
    plus.operator.should eq("<<")
    plus.identity?.should be_true
    plus.length_mode.should eq(:right)

    lexer.lexical_ties.map { |tie| {tie.left, tie.right} }.should eq([{"A", "AB"}])
    lexer.lexical_no_ties.map { |tie| {tie.left, tie.right} }.should eq([{"A", "PLUS"}])
  end

  it "maps all lexical precedence operators to identity and length modes" do
    text = <<-CRG
      grammar Modes
        start start
        tokens do
          token A : String = /a/
          token B : String = /b/
          token C : String = /c/
          token D : String = /d/
          token E : String = /e/
          token F : String = /f/
          token G : String = /g/
          lex_prec A <~ B
          lex_prec B <- C
          lex_prec C -~ D
          lex_prec D << E
          lex_prec E -< F
          lex_prec F <s G
          lex_prec A -s G
        end
        rule start : String
          | a: A => a
        end
      end
      CRG
    grammar = lower_crg(text)
    lexer = grammar.lexer_spec || raise "Missing lexer spec"
    by_operator = {} of String => Lrama::LexerSpec::LexicalPrecedence
    lexer.lexical_precedences.each { |entry| by_operator[entry.operator] = entry }
    by_operator["<~"].identity?.should be_true
    by_operator["<~"].length_mode.should eq(:longest)
    by_operator["<-"].identity?.should be_true
    by_operator["<-"].length_mode.should be_nil
    by_operator["-~"].identity?.should be_false
    by_operator["-~"].length_mode.should eq(:longest)
    by_operator["<<"].identity?.should be_true
    by_operator["<<"].length_mode.should eq(:right)
    by_operator["-<"].identity?.should be_false
    by_operator["-<"].length_mode.should eq(:right)
    by_operator["<s"].identity?.should be_true
    by_operator["<s"].length_mode.should eq(:shortest)
    by_operator["-s"].identity?.should be_false
    by_operator["-s"].length_mode.should eq(:shortest)
  end

  it "expands lexical precedence across symbol sets and yyall" do
    text = <<-CRG
      grammar Expand
        start start
        tokens do
          token A : String = /a/
          token B : String = /b/
          token C : String = /c/
          token D : String = /d/
          symbol_set BC = B, C
          lex_prec A <~ BC
          lex_prec yyall -< D
        end
        rule start : String
          | a: A => a
        end
      end
      CRG
    grammar = lower_crg(text)
    lexer = grammar.lexer_spec || raise "Missing lexer spec"
    precedences = lexer.lexical_precedences
    precedences.any? { |entry| entry.left == "A" && entry.right == "B" && entry.operator == "<~" }.should be_true
    precedences.any? { |entry| entry.left == "A" && entry.right == "C" && entry.operator == "<~" }.should be_true
    precedences.any? { |entry| entry.left == "A" && entry.right == "D" && entry.operator == "-<" }.should be_true
    precedences.any? { |entry| entry.left == "B" && entry.right == "D" && entry.operator == "-<" }.should be_true
    precedences.any? { |entry| entry.left == "C" && entry.right == "D" && entry.operator == "-<" }.should be_true
    precedences.any? { |entry| entry.left == "A" && entry.right == "A" }.should be_false
    precedences.any? { |entry| entry.left == "D" && entry.right == "D" }.should be_false
  end

  it "reports unknown tokens in lexical declarations and symbol sets" do
    unknown_prec = <<-CRG
      grammar Unknown
        start start
        tokens do
          token A : String = /a/
          lex_prec A <~ MISSING
        end
        rule start : String
          | a: A => a
        end
      end
      CRG
    ex = expect_raises(ParseError, "unknown token in lex_prec: MISSING") { lower_crg(unknown_prec) }
    ex.message.to_s.should contain("test.crg:5")

    unknown_tie = <<-CRG
      grammar UnknownTie
        start start
        tokens do
          token A : String = /a/
          lex_tie A, MISSING
        end
        rule start : String
          | a: A => a
        end
      end
      CRG
    ex = expect_raises(ParseError, "unknown token in lex_tie: MISSING") { lower_crg(unknown_tie) }
    ex.message.to_s.should contain("test.crg:5")

    unknown_set = <<-CRG
      grammar UnknownSet
        start start
        tokens do
          token A : String = /a/
          symbol_set BAD = A, MISSING
        end
        rule start : String
          | a: A => a
        end
      end
      CRG
    ex = expect_raises(ParseError, "unknown token in symbol set BAD: MISSING") { lower_crg(unknown_set) }
    ex.message.to_s.should contain("test.crg:5")
  end

  it "rejects duplicate symbol sets and self lexical precedence" do
    duplicate_set = <<-CRG
      grammar DuplicateSet
        start start
        tokens do
          token A : String = /a/
          token B : String = /b/
          symbol_set S = A
          symbol_set S = B
        end
        rule start : String
          | a: A => a
        end
      end
      CRG
    ex = expect_raises(ParseError, "duplicate symbol set: S") { lower_crg(duplicate_set) }
    ex.message.to_s.should contain("test.crg:7")

    self_prec = <<-CRG
      grammar SelfPrec
        start start
        tokens do
          token A : String = /a/
          lex_prec A <~ A
        end
        rule start : String
          | a: A => a
        end
      end
      CRG
    ex = expect_raises(ParseError, "lexical precedence cannot relate token A to itself") { lower_crg(self_prec) }
    ex.message.to_s.should contain("test.crg:5")

    expanded = <<-CRG
      grammar ExpandedSelf
        start start
        tokens do
          token A : String = /a/
          token B : String = /b/
          symbol_set AB = A, B
          lex_prec A <~ AB
        end
        rule start : String
          | a: A => a
        end
      end
      CRG
    lexer = (lower_crg(expanded).lexer_spec || raise "Missing lexer spec")
    lexer.lexical_precedences.any? { |entry| entry.left == "A" && entry.right == "A" }.should be_false
    lexer.lexical_precedences.any? { |entry| entry.left == "A" && entry.right == "B" }.should be_true
  end

  it "rejects contradictory length lexical precedence with both declarations" do
    text = <<-CRG
      grammar Contradiction
        start start
        tokens do
          token A : String = /a/
          token B : String = /b/
          lex_prec A -~ B
          lex_prec A -s B
        end
        rule start : String
          | a: A => a
        end
      end
      CRG
    ex = expect_raises(ParseError, "contradictory lexical length precedence for A and B") { lower_crg(text) }
    message = ex.message.to_s
    message.should contain("test.crg:7")
    message.should contain("A -~ B")
    message.should contain("A -s B")
    message.should contain("line 6")
    message.should contain("line 7")
  end

  it "rejects opposing right-wins length precedence" do
    text = <<-CRG
      grammar Opposing
        start start
        tokens do
          token A : String = /a/
          token B : String = /b/
          lex_prec A -< B
          lex_prec B -< A
        end
        rule start : String
          | a: A => a
        end
      end
      CRG
    ex = expect_raises(ParseError, "contradictory lexical length precedence for A and B") { lower_crg(text) }
    ex.message.to_s.should contain("test.crg:7")
  end

  it "retains cyclic identity and right-wins lexical precedence for fallback resolution" do
    identity = <<-CRG
      grammar IdentityCycle
        start start
        tokens do
          token A : String = /a/
          token B : String = /b/
          lex_prec A <~ B
          lex_prec B <- A
        end
        rule start : String
          | a: A => a
        end
      end
      CRG
    identity_lexer = lower_crg(identity).lexer_spec || raise "Missing lexer spec"
    identity_lexer.lexical_precedences.any? { |entry| entry.left == "A" && entry.right == "B" && entry.identity? }.should be_true
    identity_lexer.lexical_precedences.any? { |entry| entry.left == "B" && entry.right == "A" && entry.identity? }.should be_true

    length = <<-CRG
      grammar LengthCycle
        start start
        tokens do
          token A : String = /a/
          token B : String = /b/
          token C : String = /c/
          lex_prec A -< B
          lex_prec B -< C
          lex_prec C -< A
        end
        rule start : String
          | a: A => a
        end
      end
      CRG
    length_lexer = lower_crg(length).lexer_spec || raise "Missing lexer spec"
    length_lexer.lexical_precedences.size.should eq(3)
  end

  it "lowers error productions and precedence annotations" do
    text = <<-CRG
      grammar Errors
        start start
        precedence do
          precedence :unary
        end
        tokens do
          token NUM : Int32 = /[0-9]+/
        end
        @[precedence(:unary)]
        rule start : Int32
          | n: NUM => n
          | error => 99
        end
      end
      CRG
    grammar = lower_crg(text)
    start_rules = grammar.rules.select { |rule| rule.lhs.try(&.name) == "start" }
    start_rules.size.should eq(2)
    start_rules.any?(&.display_name.includes?("YYerror")).should be_true
    start_rules.all? { |rule| !rule.precedence_sym.nil? }.should be_true
    grammar.find_symbol_by_s_value!("NUM").tag.try(&.member).should eq("Int32")
  end
end
