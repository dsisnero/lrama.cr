require "json"
require "../../src/lrama"

# Audit-only byte cursor; production coordinates remain character based.
class Lrama::Lexer
  def vendor_audit_byte_offset
    @scanner.byte_offset
  end
end

module VendorLexerObservation
  def self.token(token)
    return unless token
    site = token[1].location!
    [token[0].to_s, token[1].s_value, [site.first_line, site.first_column, site.last_line, site.last_column]]
  end

  def self.observe(entry : JSON::Any) : JSON::Any
    lexer = Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("capture.y", entry["prefix"].as_s + entry["body"].as_s + entry["suffix"].as_s))
    prefix = body = cursor = refs = nil
    following = [] of JSON::Any
    message = nil
    begin
      prefix = token(lexer.next_token) unless entry["prefix"].as_s.empty?
      lexer.status = :c_declaration
      lexer.end_symbol = entry["end"].as_s
      captured = lexer.next_token || raise "Missing code token"
      body = token(captured)
      cursor = [lexer.line, lexer.column, lexer.vendor_audit_byte_offset]
      refs = captured[1].as(Lrama::Lexer::Token::UserCode).references.map do |ref|
        [ref.type.to_s, ref.name, ref.number, ref.index, ref.ex_tag.try(&.s_value), ref.first_column, ref.last_column]
      end
      lexer.status = :initial
      while after = lexer.next_token
        following << JSON.parse(token(after).to_json)
      end
    rescue error : Exception
      message = error.message
    end
    JSON.parse({name: entry["name"], prefix: prefix, body: body, cursor: cursor, refs: refs, following: following, error: message}.to_json)
  end
end
