require "json"
require_relative "../../lrama/lib/lrama"

def action_body_token(token)
  return nil unless token
  value = token[1]
  site = value.location
  [token[0].to_s, value.s_value, [site.first_line, site.first_column, site.last_line, site.last_column]]
end

fixture = JSON.parse(File.read("spec/fixtures/action_body_lexing/cases.json"))
group = "common"
fixture[group].each do |entry|
  text = entry["prefix"] + entry["body"] + entry["suffix"]
  lexer = Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("body.y", text))
  prefix = nil
  body = nil
  following = []
  phase = "prefix"
  message = nil
  begin
    prefix = action_body_token(lexer.next_token) unless entry["prefix"].empty?
    lexer.status = :c_declaration
    lexer.end_symbol = entry["end"]
    # Observed on exceptions; Ameba does not follow those paths.
    # ameba:disable Lint/UselessAssign
    phase = "body"
    token = lexer.next_token || raise("Missing body")
    body = action_body_token(token)
    if group == "native"
      raise "Truncated native body: #{entry["name"]}" unless token[1].s_value == entry["expected"]
    end
    lexer.status = :initial
    # ameba:disable Lint/UselessAssign
    phase = "following"
    while after = lexer.next_token
      following << JSON.parse(action_body_token(after).to_json)
    end
    phase = "complete"
  rescue => error
    message = error.message
    raise error if group == "native"
  end
  puts [entry["name"], prefix, body, following, phase, message].to_json
end
