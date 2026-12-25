require "./spec_helper"

private class ProfileFallbackLexer
  include Lrama::Runtime::Lexer

  def initialize(@tokens : Array(Lrama::Runtime::Token))
    @index = 0
  end

  def next_token : Lrama::Runtime::Token
    token = @tokens[@index]?
    @index += 1
    token || Lrama::Runtime::Token.new(0)
  end
end

describe Lrama::Runtime::Lexer do
  it "falls back to next_token for the default profile-aware contract" do
    token = Lrama::Runtime::Token.new(5)
    lexer = ProfileFallbackLexer.new([token])
    lexer.next_token_for(Lrama::Runtime::TokenProfile.new([1])).should eq(token)
  end
end
