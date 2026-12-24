require "./spec_helper"

private def lower_conflicts_crg(text : String) : Lrama::Grammar
  file = Lrama::Lexer::GrammarFile.new("conflicts.crg", text)
  ast = Lrama::Crg::Parser.new(file).parse
  grammar = Lrama::Crg::Lowerer.new(ast, file, {} of String? => String?, false).lower
  grammar.prepare
  grammar.validate!
  grammar
end

private def analyze_crg(text : String) : Array(Lrama::LexicalConflict)
  grammar = lower_conflicts_crg(text)
  spec = grammar.lexer_spec || raise "Missing lexer spec"
  Lrama::LexicalConflictAnalyzer.new(spec).analyze
end

describe Lrama::LexicalConflictAnalyzer do
  it "reports identity and length conflicts with witnesses" do
    text = <<-CRG
      grammar Conflicts
        start start
        tokens do
          token ANGLE : String = ">"
          token RSHIFT : String = ">>"
          keywords case_insensitive: IF
          token IDENT : String = /[a-z]+/
        end
        rule start : String
          | a: ANGLE => a
          | r: RSHIFT => r
          | i: IF => i
          | id: IDENT => id
        end
      end
      CRG
    conflicts = analyze_crg(text)
    shape = conflicts.map { |conflict| {conflict.left, conflict.right, conflict.kind, conflict.witness, conflict.left_length, conflict.right_length} }
    shape.should contain({"ANGLE", "RSHIFT", :length, ">>", 1, 2})
    shape.should contain({"IF", "IDENT", :identity, "if", 2, 2})
    length = conflicts.find! { |conflict| conflict.left == "IF" && conflict.right == "IDENT" && conflict.kind == :length }
    length.witness.should eq("iF")
    length.left_length.should eq(2)
    length.right_length.should eq(1)
    conflicts.none? { |conflict| conflict.left == "ANGLE" && conflict.right == "RSHIFT" && conflict.kind == :identity }.should be_true
    conflicts.all? { |conflict| conflict.resolution == :unresolved && conflict.winner.nil? }.should be_true
    conflicts.all? { |conflict| conflict.states == ["INITIAL"] }.should be_true
  end

  it "excludes skip and layout patterns from token conflict analysis" do
    text = <<-CRG
      grammar Excluded
        start start
        tokens do
          skip /[a-z]+/
          layout /[0-9]+/
          token IDENT : String = /[a-z]+/
          token NUM : String = /[0-9]+/
        end
        rule start : String
          | i: IDENT => i
          | n: NUM => n
        end
      end
      CRG
    analyze_crg(text).should be_empty
  end

  it "reports only conflicts in shared lexer states" do
    text = <<-CRG
      grammar Filtered
        start start
        tokens do
          state STRING
          token WORD : String = /[a-z]+/ in: INITIAL
          token TEXT : String = /[a-z]+/ in: STRING
        end
        rule start : String
          | word: WORD => word
          | text: TEXT => text
        end
      end
      CRG
    analyze_crg(text).should be_empty
  end

  it "resolves conflicts from lexical precedence declarations" do
    text = <<-CRG
      grammar Resolved
        start start
        tokens do
          token ANGLE : String = ">"
          token RSHIFT : String = ">>"
          keywords case_insensitive: IF
          token IDENT : String = /[a-z]+/
          symbol_set KEYWORDS = IF
          lex_prec ANGLE <~ RSHIFT
          lex_prec IDENT <~ KEYWORDS
        end
        rule start : String
          | a: ANGLE => a
          | r: RSHIFT => r
          | i: IF => i
          | id: IDENT => id
        end
      end
      CRG
    conflicts = analyze_crg(text)
    length = conflicts.find! { |conflict| conflict.left == "ANGLE" && conflict.right == "RSHIFT" && conflict.kind == :length }
    length.resolution.should eq(:resolved)
    length.winner.should eq("RSHIFT")
    length.operator.should eq("<~")

    identity = conflicts.find! { |conflict| conflict.left == "IF" && conflict.right == "IDENT" && conflict.kind == :identity }
    identity.resolution.should eq(:resolved)
    identity.winner.should eq("IF")
    identity.operator.should eq("<~")

    ident_length = conflicts.find! { |conflict| conflict.left == "IF" && conflict.right == "IDENT" && conflict.kind == :length }
    ident_length.witness.should eq("iF")
    ident_length.resolution.should eq(:resolved)
    ident_length.winner.should eq("IF")
    ident_length.operator.should eq("<~")
  end

  it "resolves longest length conflicts toward the longer token match" do
    text = <<-CRG
      grammar Longest
        start start
        tokens do
          token IF : String = "if"
          token IDENT : String = /[a-z]+/
          lex_prec IDENT <~ IF
        end
        rule start : String
          | i: IF => i
          | id: IDENT => id
        end
      end
      CRG
    conflicts = analyze_crg(text)
    identity = conflicts.find! { |conflict| conflict.kind == :identity }
    identity.witness.should eq("if")
    identity.winner.should eq("IF")
    length = conflicts.find! { |conflict| conflict.kind == :length }
    length.witness.should eq("ifa")
    length.left_length.should eq(2)
    length.right_length.should eq(3)
    length.resolution.should eq(:resolved)
    length.winner.should eq("IDENT")
    length.operator.should eq("<~")
  end

  it "resolves length conflicts with shortest and right-wins precedence" do
    shortest = <<-CRG
      grammar Shortest
        start start
        tokens do
          token ANGLE : String = ">"
          token RSHIFT : String = ">>"
          lex_prec ANGLE -s RSHIFT
        end
        rule start : String
          | a: ANGLE => a
          | r: RSHIFT => r
        end
      end
      CRG
    conflict = analyze_crg(shortest).find! { |entry| entry.kind == :length }
    conflict.resolution.should eq(:resolved)
    conflict.winner.should eq("ANGLE")
    conflict.operator.should eq("-s")

    right_wins = shortest.sub("-s", "-<")
    conflict = analyze_crg(right_wins).find! { |entry| entry.kind == :length }
    conflict.resolution.should eq(:resolved)
    conflict.winner.should eq("RSHIFT")
    conflict.operator.should eq("-<")
  end

  it "records tie, no-tie and unresolved statuses" do
    template = ->(declaration : String) do
      <<-CRG
        grammar Ties
          start start
          tokens do
            token A : String = /[a-z]+/
            token B : String = /if/
            symbol_set AB = A, B
            #{declaration}
          end
          rule start : String
            | a: A => a
            | b: B => b
          end
        end
        CRG
    end
    tied = analyze_crg(template.call("lex_tie A, AB"))
    tied.should_not be_empty
    tied.all? { |conflict| conflict.resolution == :tied && conflict.winner.nil? }.should be_true

    no_tie = analyze_crg(template.call("lex_no_tie A, B"))
    no_tie.all? { |conflict| conflict.resolution == :no_tie && conflict.winner.nil? }.should be_true

    unresolved = analyze_crg(template.call(""))
    unresolved.all? { |conflict| conflict.resolution == :unresolved && conflict.winner.nil? }.should be_true
  end
end
