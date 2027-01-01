require 'json'
require 'open3'
require 'fileutils'
require 'rbconfig'
root = File.expand_path(ARGV.fetch(0))
if File.exist?(File.join(root, '.git')) || !ARGV.include?('--receipt')
  raise 'Unexpected source pin' unless IO.popen(['git', '-C', root, 'rev-parse', 'HEAD'], &:read).strip == '15a5a018d11f59d04503b7591ce716d35f2bb565'
  raise 'Dirty source' unless system('git', '-C', root, 'diff', '--quiet', 'HEAD', '--')
end
require File.join(root, 'lib/lrama')
def site(loc)
  loc && [loc.first_line,loc.first_column,loc.last_line,loc.last_column]
end
def tag(value)
  value && [value.s_value, site(value.location)]
end
def types(grammar)
  grammar.types.map { |type| [type.id.name, type.id.kind.to_s,tag(type.tag),site(type.location)] }
end
records=JSON.parse(File.read('spec/fixtures/vendor/types/cases.json',encoding:'UTF-8')).map do |entry|
  value = if entry.fetch('kind')=='cli'
    folder='temp/vendor-types';FileUtils.mkdir_p(folder)
    input="#{folder}/input.y";output="#{folder}/parser.out";report="#{folder}/report.out"
    File.write(input,entry.fetch('text'));File.write(output,"existing output\n");File.write(report,"existing report\n")
    stdout,stderr,status=Open3.capture3(RbConfig.ruby,'-EUTF-8',File.join(root,'exe/lrama'),"--define=lr.type=#{entry.fetch('mode')}",'--report=states',"--report-file=#{report}",'-o',output,input)
    raise 'Unexpected source process status' unless [0,1].include?(status.exitstatus)
    [status.exitstatus,stdout,stderr,File.read(output)!="existing output\n",File.read(report)!="existing report\n"]
  else
    begin
      grammar=Lrama::Parser.new(entry.fetch('text'),'types.y').parse
      if entry.fetch('kind')=='api'
        first=grammar.types.first;original=grammar.types
        replacement=original.dup;grammar.types=replacement
        replacement.clear if entry.fetch('operation').start_with?('clear')
        id=Lrama::Lexer::Token::Ident.new(s_value:entry.fetch('operation')=='new-name' ? 'other' : 'start',location:grammar.rule_builders.first.lhs_location)
        begin
          result=grammar.add_type(id:id,tag:entry.fetch('operation').end_with?('untyped') ? nil : first.tag)
          ['ok',types(grammar),result.equal?(replacement),grammar.types.equal?(replacement),original.first.equal?(first),replacement.first&.tag&.equal?(first.tag)]
        rescue StandardError => e
          ['error',e.is_a?(ParseError) ? 'parse' : 'other',e.message,types(grammar),grammar.types.equal?(replacement)]
        end
      else
        before=types(grammar);grammar.prepare
        ['ok',before,types(grammar),grammar.symbols.map { |sym| [sym.name,sym.term?,sym.alias_name,sym.token_id,tag(sym.tag)] }]
      end
    rescue StandardError => e
      raise if e.is_a?(NoMethodError)
      ['error',e.is_a?(ParseError) ? 'parse' : 'other',e.message]
    end
  end
  {name:entry.fetch('name'),value:value}
end
if ARGV.include?('--receipt')
  expected=File.readlines('spec/fixtures/vendor/types/oracle.jsonl',encoding:'UTF-8').map { |line| JSON.parse(line) }
  raise 'Source type observations changed' unless records.map { |row| JSON.parse(row.to_json) }==expected
  puts({version:1,tests:[{id:'vendor-types-source',collected:records.size,executed:records.size,passed:records.size,skipped:0}]}.to_json)
else
  records.each { |row| puts row.to_json }
end
