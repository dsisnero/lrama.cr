#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
export CRYSTAL_CACHE_DIR="${CRYSTAL_CACHE_DIR:-$PWD/.crystal-cache}"
scratch="$PWD/temp/pslr-fixtures"
mkdir -p "$scratch"

declare -a fixtures=(
  "template_argument_lists pslr_template_parser"
  "shift_chain pslr_shift_parser"
  "mixed_context pslr_mixed_parser"
  "layout_comment pslr_layout_parser"
  "token_action pslr_action_parser"
  "fallback_precedence pslr_fallback_parser"
  "fallback_profiles pslr_fallback_profiles_parser"
  "layout_comments pslr_layout_comments_parser"
)
for entry in "${fixtures[@]}"; do
  read -r fixture output <<<"$entry"
  crystal run src/lrama/main.cr -- "spec/fixtures/pslr/$fixture.crg" -o "$scratch/$output.cr"
done

cat > "$scratch/pslr_fixtures_driver.cr" <<'CR'
require "./pslr_template_parser"
require "./pslr_shift_parser"
require "./pslr_mixed_parser"
require "./pslr_layout_parser"
require "./pslr_action_parser"
require "./pslr_fallback_parser"
require "./pslr_fallback_profiles_parser"
require "./pslr_layout_comments_parser"

def parse(parser, lexer) : Tuple(Int32, String?)
  status = parser.parse(lexer)
  {status, parser.result}
end

parser = PslrTemplateParser.new
status, result = parse(parser, PslrTemplateParserLexer.new("vector<list<string>> v;"))
puts "template=#{status}:#{result.inspect}"
parser = PslrTemplateParser.new
status, result = parse(parser, PslrTemplateParserLexer.new("a >> b;"))
puts "expr=#{status}:#{result.inspect}"

parser = PslrShiftParser.new
status, result = parse(parser, PslrShiftParserLexer.new("< # >"))
puts "shift_template=#{status}:#{result.inspect}"
parser = PslrShiftParser.new
status, result = parse(parser, PslrShiftParserLexer.new("@ # >> foo"))
puts "shift_expr=#{status}:#{result.inspect}"

{
  {"p # if", "kw"},
  {"q # if", "id"},
  {"< # >", "template"},
  {"@ # >> foo", "shift"},
}.each do |input, label|
  parser = PslrMixedParser.new
  status, result = parse(parser, PslrMixedParserLexer.new(input))
  puts "mixed_#{label}=#{status}:#{result.inspect}"
end

parser = PslrLayoutParser.new
status, result = parse(parser, PslrLayoutParserLexer.new("a/* comment */ / b;"))
puts "layout=#{status}:#{result.inspect}"

parser = PslrActionParser.new
status, result = parse(parser, PslrActionParserLexer.new("abc 123;"))
puts "action=#{status}:#{result.inspect}"

empty = Lrama::Runtime::TokenProfile.new([] of Int32)
{
  {"/*a*/ b /*c*/", PslrFallbackParser::YYSYMBOL_COM, "com"},
  {"ab", PslrFallbackParser::YYSYMBOL_B, "b"},
  {"non-euclidean", PslrFallbackParser::YYSYMBOL_NON, "non"},
  {"z", PslrFallbackParser::YYSYMBOL_ZA, "za"},
  {"@", PslrFallbackParser::YYSYMBOL_PB, "pb"},
  {"cd", PslrFallbackParser::YYSYMBOL_IB, "ib"},
  {"~", PslrFallbackParser::YYSYMBOL_CYC_A, "cyc_a"},
}.each do |input, expected, label|
  token = PslrFallbackParserLexer.new(input).next_token_for(empty)
  puts "#{label}=#{token.sym == expected}:#{token.value}"
end
eof = PslrFallbackParserLexer.new("").next_token_for(empty)
puts "eof=#{eof.sym == PslrFallbackParser::YYSYMBOL_YYEOF}"

[
  {"ab", PslrFallbackProfilesParser::YYSYMBOL_C, 2},
  {"aab", PslrFallbackProfilesParser::YYSYMBOL_B, 3},
  {"aaaaab", PslrFallbackProfilesParser::YYSYMBOL_B, 6},
  {"aaaaa", PslrFallbackProfilesParser::YYSYMBOL_A, 2},
  {"dddddd", PslrFallbackProfilesParser::YYSYMBOL_SHORT, 1},
  {"ffffff", PslrFallbackProfilesParser::YYSYMBOL_REPEAT, 6},
  {"eeeeee", PslrFallbackProfilesParser::YYSYMBOL_SELF, 1},
].each do |input, symbol, length|
  token = PslrFallbackProfilesParserLexer.new(input).next_token
  puts "profile_#{input}=#{token.sym == symbol}:#{token.value == length}"
end

parser = PslrLayoutCommentsParser.new
status = parser.parse(PslrLayoutCommentsParserLexer.new("a / b"))
puts "layout_comments=#{status}:#{parser.result.inspect}"
parser = PslrLayoutCommentsParser.new
status = parser.parse(PslrLayoutCommentsParserLexer.new("a//x\n/b"))
puts "layout_line=#{status}:#{parser.result.inspect}"
lexer = PslrLayoutCommentsParserLexer.new("a   ")
first = lexer.next_token
eof = lexer.next_token
puts "layout_eof=#{first.value.inspect}:#{eof.sym == PslrLayoutCommentsParser::YYEOF}:#{lexer.layout_text.inspect}:#{lexer.layout_length}"
CR

cat > "$scratch/pslr_fixtures.expected" <<'EXPECTED'
template=0:"decl"
expr=0:"expr"
shift_template=0:"template"
shift_expr=0:"shift"
mixed_kw=0:"kw"
mixed_id=0:"id"
mixed_template=0:"template"
mixed_shift=0:"shift"
layout=0:"ok"
action=0:"ABC:123"
com=true:5
b=true:2
non=true:4
za=true:1
pb=true:1
ib=true:2
cyc_a=true:1
eof=true
profile_ab=true:true
profile_aab=true:true
profile_aaaaab=true:true
profile_aaaaa=true:true
profile_dddddd=true:true
profile_ffffff=true:true
profile_eeeeee=true:true
layout_comments=0:"ok"
layout_line=0:"ok"
layout_eof="a":true:"   ":3
EXPECTED

crystal build "$scratch/pslr_template_parser.cr" -o "$scratch/pslr_template_parser"
crystal build "$scratch/pslr_fixtures_driver.cr" -o "$scratch/pslr_fixtures_driver"
"$scratch/pslr_fixtures_driver" > "$scratch/pslr_fixtures.out"
diff -u "$scratch/pslr_fixtures.expected" "$scratch/pslr_fixtures.out"
echo "PSLR fixture parsers match upstream template/shift/mixed/layout/action/fallback-profile expectations."
