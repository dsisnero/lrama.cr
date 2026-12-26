require "./parser"
require "json"

class DeferredParser < Parser
  getter deferred_events = [] of String

  def deferred_lac? : Bool
    lookahead_correction?
  end

  def deferred_token_name(symbol : Int32) : String
    token_name(symbol)
  end

  protected def runtime_initial_action : Nil
    deferred_events << "initial"
    super
  end

  protected def runtime_after_shift : Nil
    deferred_events << "shift"
    super
  end

  protected def runtime_before_reduce(length : Int32) : Nil
    deferred_events << "before:#{length}"
    super
  end

  protected def runtime_after_reduce(length : Int32) : Nil
    deferred_events << "after:#{length}"
    super
  end

  protected def runtime_after_shift_error_token : Nil
    deferred_events << "error-shift"
    super
  end

  protected def runtime_after_pop_stack(length : Int32) : Nil
    deferred_events << "pop:#{length}"
    super
  end

  def reduce(rule : Int32, values : Array(Lrama::Runtime::Value), locations : Array(Lrama::Runtime::Location?)) : Lrama::Runtime::Value
    deferred_events << "reduce:#{token_name(yyr1[rule])}"
    super
  end

  protected def on_error(token : Lrama::Runtime::Token, expected_tokens : Array(String)?)
    deferred_events << "error:#{token_name(token.sym)}"
    super
  end
end

class DeferredRecordingLexer
  include Lrama::Runtime::Lexer
  getter delivered = [] of String

  def initialize(input : String, @parser : DeferredParser)
    @lexer = ParserLexer.new(input)
  end

  def next_token : Lrama::Runtime::Token
    record(@lexer.next_token)
  end

  def next_token_for(profile : Lrama::Runtime::TokenProfile) : Lrama::Runtime::Token
    record(@lexer.next_token_for(profile))
  end

  private def record(token : Lrama::Runtime::Token)
    delivered << @parser.deferred_token_name(token.sym)
    token
  end
end

["a b", "a x c", "x"].each do |input|
  parser = DeferredParser.new
  lexer = DeferredRecordingLexer.new(input, parser)
  status = parser.parse(lexer)
  puts({input, status, parser.result.as(String?), parser.diagnostics.map(&.message), parser.deferred_events, lexer.delivered}.to_json)
end
puts({"lac", DeferredParser.new.deferred_lac?}.to_json)
