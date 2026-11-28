require "./spec_helper"

private def resolver_location
  grammar_file = Lrama::Lexer::GrammarFile.new("resolver.y", "%%")
  Lrama::Lexer::Location.new(
    grammar_file: grammar_file,
    first_line: 1,
    first_column: 0,
    last_line: 1,
    last_column: 1
  )
end

describe Lrama::Grammar::Parameterized::Resolver do
  it "finds rules by name and argument count" do
    location = resolver_location
    resolver = Lrama::Grammar::Parameterized::Resolver.new
    rhs = Lrama::Grammar::Parameterized::Rhs.new
    params = [] of Lrama::Lexer::Token::Base
    params << Lrama::Lexer::Token::Ident.new("X", location: location)
    rule = Lrama::Grammar::Parameterized::Rule.new("list", params, [rhs])
    resolver.add_rule(rule)

    token = Lrama::Lexer::Token::InstantiateRule.new(
      "list",
      location: location,
      args: params
    )
    resolver.find_rule(token).should eq rule
  end

  it "raises for invalid argument count" do
    location = resolver_location
    resolver = Lrama::Grammar::Parameterized::Resolver.new
    rhs = Lrama::Grammar::Parameterized::Rhs.new
    params = [] of Lrama::Lexer::Token::Base
    params << Lrama::Lexer::Token::Ident.new("X", location: location)
    rule = Lrama::Grammar::Parameterized::Rule.new("list", params, [rhs])
    resolver.add_rule(rule)

    token = Lrama::Lexer::Token::InstantiateRule.new("list", location: location, args: [] of Lrama::Lexer::Token::Base)
    expect_raises(Exception, "Invalid number of arguments. `list`") do
      resolver.find_rule(token)
    end
  end
end

describe Lrama::Grammar::Parameterized::Rhs do
  it "rewrites cached action references without changing the source template" do
    location = resolver_location
    parameter = Lrama::Lexer::Token::Ident.new("X", location)
    argument = Lrama::Lexer::Token::Ident.new("NUM", location)
    rhs = Lrama::Grammar::Parameterized::Rhs.new
    rhs.symbols << parameter
    template = Lrama::Lexer::Token::UserCode.new("$X", location)
    rhs.user_code = template
    bindings = Lrama::Grammar::Binding.new(
      [parameter] of Lrama::Lexer::Token::Base,
      [argument] of Lrama::Lexer::Token::Base
    )
    resolved = rhs.resolve_user_code(bindings)
    resolved.should_not be_nil
    if resolved
      resolved.references.first.name.should eq("NUM")
      resolved.s_value.should eq("$X")
    end
    template.references.first.name.should eq("X")
  end
end

describe Lrama::Grammar::Parameterized::Rhs do
  it "returns nil when there is no action template" do
    rhs = Lrama::Grammar::Parameterized::Rhs.new
    bindings = Lrama::Grammar::Binding.new([] of Lrama::Lexer::Token::Base, [] of Lrama::Lexer::Token::Base)
    rhs.resolve_user_code(bindings).should be_nil
  end

  it "preserves unrelated and numeric references while renaming parameters" do
    location = resolver_location
    parameter = Lrama::Lexer::Token::Ident.new("X", location)
    argument = Lrama::Lexer::Token::Ident.new("NUM", location)
    rhs = Lrama::Grammar::Parameterized::Rhs.new
    rhs.symbols << parameter
    rhs.user_code = Lrama::Lexer::Token::UserCode.new("$X + $other + $1", location)
    bindings = Lrama::Grammar::Binding.new(
      [parameter] of Lrama::Lexer::Token::Base,
      [argument] of Lrama::Lexer::Token::Base
    )
    resolved = rhs.resolve_user_code(bindings)
    resolved.should_not be_nil
    if resolved
      references = resolved.references
      references.map(&.name).should eq(["NUM", "other", nil])
      references.last.number.should eq(1)
      references.last.index.should eq(1)
    end
  end
end
