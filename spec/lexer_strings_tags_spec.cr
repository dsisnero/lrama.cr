require "json"
require "./spec_helper"

private def strings_tags_parse(text : String)
  Lrama::GrammarParser.new(Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("aliases.y", text))).parse
end

describe "Quoted aliases and member tags" do
  JSON.parse(File.read("spec/fixtures/lexer_strings_tags/cases.json"))["lexical"].as_a.each do |entry|
    if literal = entry["literal"]?
      it "lexes the full raw token and site: #{entry["name"].as_s}" do
        text = entry["text"].as_s
        lexer = Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("lexer.y", text))
        kind = entry["kind"].as_s
        found = false
        while token = lexer.next_token
          next unless token[0].to_s == kind
          token[1].s_value.should eq(literal.as_s)
          site = token[1].location!
          start = text.index(literal.as_s) || raise "Missing fixture token"
          [site.first_line, site.first_column, site.last_line, site.last_column].should eq([1, start, 1, start + literal.as_s.size])
          found = true
        end
        found.should be_true
      end
    elsif entry["reject"]?
      it "rejects malformed token syntax: #{entry["name"].as_s}" do
        lexer = Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("lexer.y", entry["text"].as_s))
        expect_raises(ParseError, "Unexpected token") do
          while lexer.next_token
          end
        end
      end
    end
  end

  it "resolves an escaped alias to the same declared terminal through normalization" do
    literal = %q("\"")
    grammar = strings_tags_parse("%token QUOTE #{literal}\n%%\nstart: #{literal};\n")
    grammar.prepare
    grammar.validate!
    token = grammar.find_symbol_by_s_value!("QUOTE")
    token.alias_name.should eq(literal)
    grammar.rules.last.rhs!.first.same?(token).should be_true
  end

  it "retains member tags in declarations, types and bound action references" do
    text = "%token <value.pointer->integer> NUM\n%type <value.integer> start\n%%\nstart: NUM { $<value.integer>$ = $<value.pointer->integer>1; };\n"
    grammar = strings_tags_parse(text)
    grammar.prepare
    grammar.validate!
    grammar.find_symbol_by_s_value!("NUM").tag.try(&.member).should eq("value.pointer->integer")
    grammar.types.first.tag.try(&.member).should eq("value.integer")
    code = grammar.rules.last.token_code || raise "Missing action"
    code.references.map { |ref| ref.ex_tag.try(&.s_value) }.should eq(["<value.integer>", "<value.pointer->integer>"])
    code.references.last.index.should eq(1)
  end

  it "recognizes structured typed reference forms and retains the cache" do
    text = " $<value.integer>1 $<a->b>$ $<a.b>[expr.right] $<a->b>foo "
    file = Lrama::Lexer::GrammarFile.new("action.y", text)
    code = Lrama::Lexer::Token::UserCode.new(text, Lrama::Lexer::Location.new(file, 1, 0, 1, text.size))
    refs = code.references
    refs.size.should eq(4)
    refs.map { |ref| ref.ex_tag.try(&.s_value) }.should eq(["<value.integer>", "<a->b>", "<a.b>", "<a->b>"])
    code.references.same?(refs).should be_true
  end

  it "does not recognize unsupported numeric or malformed path tags in action references" do
    text = " $<1>1 $<a..b>1 $<a->1>1 "
    file = Lrama::Lexer::GrammarFile.new("action.y", text)
    code = Lrama::Lexer::Token::UserCode.new(text, Lrama::Lexer::Location.new(file, 1, 0, 1, text.size))
    code.references.should be_empty
  end
end
