require "./spec_helper"

private def projection_grammar
  text = "%after-shift first\n%after-shift second\n%before-reduce before\n%after-reduce after\n%after-shift-error-token shifted\n%after-pop-stack popped\n%union { int value; }\n%initial-action { $$ = 1; @$ = here; }\n%code requires { first(); }\n%code requires { second(); }\n%%\nstart: %empty;\n"
  Lrama::GrammarParser.new(Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("projections.y", text))).parse
end

describe Lrama::Grammar do
  it "retains hook token identity, value and source location with last declaration winning" do
    grammar = projection_grammar
    declarations = grammar.nodes.select(Lrama::Grammar::Node::AfterShiftDecl)
    token = grammar.after_shift || raise "Missing hook"
    token.should be_a(Lrama::Lexer::Token::Ident)
    token.same?(declarations.last.id).should be_true
    token.s_value.should eq("second")
    token.first_line.should eq(2)
    grammar.prepare
    grammar.after_shift.same?(token).should be_true
  end

  it "projects initial action and union through typed wrappers sharing the canonical code tokens" do
    grammar = projection_grammar
    action_node = grammar.nodes.select(Lrama::Grammar::Node::InitialActionDecl).first
    action = grammar.initial_action || raise "Missing action"
    action.should be_a(Lrama::Grammar::Code::InitialActionCode)
    action.type.should eq(:initial_action)
    action.token_code.same?(action_node.code).should be_true
    action.column.should eq(action_node.code.first_column)
    union_node = grammar.nodes.select(Lrama::Grammar::Node::UnionDecl).first
    union = grammar.union || raise "Missing union"
    union.code.should be_a(Lrama::Grammar::Code::NoReferenceCode)
    union.code.type.should eq(:union)
    union.code.token_code.same?(union_node.code).should be_true
    grammar.union_code.same?(union_node.code).should be_true
    union.lineno.should eq(union_node.location.first_line)
  end

  it "preserves ordered duplicate percent-code strings with source reader names" do
    codes = projection_grammar.percent_codes
    codes.map(&.name).should eq(["requires", "requires"])
    codes.map(&.code).should eq([" first(); ", " second(); "])
    codes.map(&.id).should eq(codes.map(&.name))
  end

  it "keeps the raw union view synchronized with the canonical wrapper" do
    grammar = projection_grammar
    token = grammar.union_code || raise "Missing union token"
    wrapper = Lrama::Grammar::Code::NoReferenceCode.new(:union, token)
    union = grammar.set_union(wrapper, 42)
    grammar.union.same?(union).should be_true
    union.code.same?(wrapper).should be_true
    union.lineno.should eq(42)
    grammar.union_code = nil
    grammar.union.should be_nil
    grammar.union_code = token
    grammar.union.try(&.code.token_code.same?(token)).should be_true
  end
end

describe Lrama::Grammar::Code do
  it "compares wrapper class, type and token value independently of source location" do
    first = Lrama::Lexer::Location.new(Lrama::Lexer::GrammarFile.new("first.y", "abc"), 1, 0, 1, 3)
    second = Lrama::Lexer::Location.new(Lrama::Lexer::GrammarFile.new("second.y", "abc"), 1, 1, 1, 3)
    left = Lrama::Grammar::Code::NoReferenceCode.new(:union, Lrama::Lexer::Token::UserCode.new("abc", first))
    right = Lrama::Grammar::Code::NoReferenceCode.new(:union, Lrama::Lexer::Token::UserCode.new("abc", second))
    left.should eq(right)
    left.hash.should eq(right.hash)
    left.should_not eq(Lrama::Grammar::Code::NoReferenceCode.new(:param, right.token_code))
    left.should_not eq(Lrama::Grammar::Code::InitialActionCode.new(:union, right.token_code))
  end
end

describe Lrama::Grammar do
  it "keeps native raw-token adapters backed by canonical wrappers and strings" do
    grammar = projection_grammar
    token = (grammar.initial_action || raise "Missing action").token_code
    grammar.initial_action = token
    action = grammar.initial_action || raise "Missing wrapped action"
    action.type.should eq(:initial_action)
    action.token_code.same?(token).should be_true
    union = Lrama::Grammar::Union.new(token, 12)
    union.code.should be_a(Lrama::Grammar::Code::NoReferenceCode)
    union.code.token_code.same?(token).should be_true
    union.lineno.should eq(12)
    code = Lrama::Grammar::PercentCode.new("top", token)
    code.name.should eq("top")
    code.id.should eq(code.name)
    code.code.should eq(token.s_value)
  end
end
