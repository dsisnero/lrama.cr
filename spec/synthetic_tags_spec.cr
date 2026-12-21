require "./spec_helper"

describe "Locationless synthetic tags" do
  it "constructs a Tag without inventing a source site" do
    tag = Lrama::Lexer::Token::Tag.new("<value>")
    tag.location.should be_nil
    tag.loc.should be_nil
    tag.member.should eq("value")
    tag.to_s.should eq("value: `<value>`, location: ")
  end

  it "gives explicit reference tags nil locations while retaining the code site" do
    file = Lrama::Lexer::GrammarFile.new("tags.y", "$<value>$ = $<value>1;")
    site = Lrama::Lexer::Location.new(file, 1, 0, 1, 22)
    code = Lrama::Lexer::Token::UserCode.new(file.text, site)
    code.location.same?(site).should be_true
    code.references.size.should eq(2)
    code.references.each do |reference|
      tag = reference.ex_tag || raise "Missing explicit tag"
      tag.s_value.should eq("<value>")
      tag.location.should be_nil
      tag.loc.should be_nil
    end
  end

  it "retains an explicit site and compares tag values independently of provenance" do
    file = Lrama::Lexer::GrammarFile.new("tags.y", "<value>")
    site = Lrama::Lexer::Location.new(file, 1, 0, 1, 7)
    located = Lrama::Lexer::Token::Tag.new("<value>", site)
    synthetic = Lrama::Lexer::Token::Tag.new("<value>", nil)
    located.location!.same?(site).should be_true
    located.loc.same?(site).should be_true
    located.first_line.should eq(1)
    located.last_column.should eq(7)
    synthetic.should eq(located)
    synthetic.member.should eq(located.member)
  end

  it "rejects coordinate access without creating a source occurrence" do
    tag = Lrama::Lexer::Token::Tag.new("<value>")
    expect_raises(Exception, "Token has no source location") { tag.location! }
    expect_raises(Exception, "Token has no source location") { tag.first_line }
    expect_raises(Exception, "Token has no source location") { tag.first_column }
    expect_raises(Exception, "Token has no source location") { tag.last_line }
    expect_raises(Exception, "Token has no source location") { tag.last_column }
    tag.location.should be_nil
  end

  it "caches locationless tags when scanning locationless code" do
    code = Lrama::Lexer::Token::UserCode.new("$<value>$ = $<value>1;")
    references = code.references
    code.location.should be_nil
    references.same?(code.references).should be_true
    references.first.ex_tag.same?(code.references.first.ex_tag).should be_true
    references.first.ex_tag.try(&.location).should be_nil
    references.map(&.first_column).should eq([0, 12])
    references.map(&.last_column).should eq([9, 21])
  end
end
