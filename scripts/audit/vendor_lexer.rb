require 'json'

root = File.expand_path(ARGV.fetch(0))
pin = IO.popen(['git', '-C', root, 'rev-parse', 'HEAD'], &:read).strip
raise 'Unexpected source pin' unless pin == '15a5a018d11f59d04503b7591ce716d35f2bb565'

$LOAD_PATH.unshift(File.join(root, 'lib'))
require 'lrama'

def observed_token(token)
  return nil unless token

  site = token[1].location
  [token[0].to_s, token[1].s_value,
   [site.first_line, site.first_column, site.last_line, site.last_column]]
end

cases = JSON.parse(File.read(ARGV[1] || 'spec/fixtures/vendor/lexer/cases.json'))
cases.each do |entry|
  text = entry['prefix'] + entry['body'] + entry['suffix']
  lexer = Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new('capture.y', text))
  prefix = body = cursor = refs = nil
  following = []
  error = nil
  begin
    prefix = observed_token(lexer.next_token) unless entry['prefix'].empty?
    lexer.status = :c_declaration
    lexer.end_symbol = entry['end']
    token = lexer.next_token
    body = observed_token(token)
    cursor = [lexer.line, lexer.column, lexer.instance_variable_get(:@scanner).pos]
    refs = token[1].references.map do |ref|
      [ref.type.to_s, ref.name, ref.number, ref.index, ref.ex_tag&.s_value,
       ref.first_column, ref.last_column]
    end
    lexer.status = :initial
    while (token = lexer.next_token)
      following << observed_token(token)
    end
  rescue StandardError => ex
    error = ex.message
  end
  puts JSON.generate(name: entry['name'], prefix: prefix, body: body,
                     cursor: cursor, refs: refs, following: following, error: error)
end
