require "./spec_helper"

describe Lrama::Lexer::GrammarFile do
  it "drops trailing empty fields while retaining interior blank lines" do
    Lrama::Lexer::GrammarFile.new("test.y", "").lines.should eq([] of String)
    Lrama::Lexer::GrammarFile.new("test.y", "\n\n").lines.should eq([] of String)
    Lrama::Lexer::GrammarFile.new("test.y", "a\n\nb\n\n").lines.should eq(["a", "", "b"])
  end
end

describe Lrama::Lexer::Location do
  it "includes exactly one final newline in public formatted diagnostics" do
    file = Lrama::Lexer::GrammarFile.new("test.y", "abc\n")
    location = Lrama::Lexer::Location.new(file, 1, 1, 1, 3)
    location.error_with_carets.should eq("   1 | abc\n     |  ^~\n")
    location.generate_error_message("ERROR").should eq("test.y:1:1: ERROR\n   1 | abc\n     |  ^~\n")
  end

  it "retains tabs in caret indentation and counts Unicode characters" do
    file = Lrama::Lexer::GrammarFile.new("test.y", "\t规则 xyz")
    location = Lrama::Lexer::Location.new(file, 1, 3, 1, 7)
    location.error_with_carets.should eq("   1 | \t规则 xyz\n     | \t  ^~~~\n")
    partial = location.partial_location(1, 3)
    {partial.first_line, partial.first_column, partial.last_line, partial.last_column}.should eq({1, 4, 1, 6})
  end
end

describe Lrama::Lexer::Location do
  it "uses its coordinate display in interpolation and IO output" do
    file = Lrama::Lexer::GrammarFile.new("test.y", "abc")
    location = Lrama::Lexer::Location.new(file, 1, 0, 1, 3)
    "#{location}".should eq("test.y (1,0)-(1,3)")
    output = IO::Memory.new
    output << location
    output.to_s.should eq(location.to_s)
  end
end

describe Lrama::Lexer::GrammarFile do
  it "returns its mutable cached line array without changing source text" do
    file = Lrama::Lexer::GrammarFile.new("cache.y", "first\n\n")
    lines = file.lines
    lines << "injected"
    file.lines.same?(lines).should be_true
    file.lines.should eq(["first", "injected"])
    file.text.should eq("first\n\n")
  end
end
