#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
export CRYSTAL_CACHE_DIR="${CRYSTAL_CACHE_DIR:-$PWD/.crystal-cache}"
scratch="$PWD/temp/crystal-generator-features"
mkdir -p "$scratch"

cat > "$scratch/lexer_error.y" <<'Y'
%{
require "../../src/lrama/runtime"
%}
%define lexer.error_token true
%locations
%token NUM SEMI
%lexer {
  token NUM /[0-9]+/ int
  token SEMI ";"
  skip /[ ]+/
}
%%
start: NUM SEMI { puts "ok" } | error SEMI { puts "recovered" };
%%
begin
  parser = LexerError.new
  status = parser.parse(LexerErrorLexer.new("?;"))
  puts "status=#{status} diagnostics=#{parser.diagnostics.size}"
  puts "message=#{parser.diagnostics.first?.try(&.message)}"
rescue error
  puts "raised=#{error.message}"
end
Y
crystal run src/lrama/main.cr -- -e "$scratch/lexer_error.y" -o "$scratch/lexer_error.cr"
for backend in default logos; do
  flags=()
  if [[ "$backend" == logos ]]; then flags=(-Duse_logos_generated_lexer); fi
  crystal build ${flags[@]+"${flags[@]}"} "$scratch/lexer_error.cr" -o "$scratch/lexer_error-$backend"
  "$scratch/lexer_error-$backend" > "$scratch/lexer_error-$backend.out"
  cat > "$scratch/lexer_error.expected" <<'EXPECTED'
recovered
status=0 diagnostics=1
message=syntax error, expected: NUM
EXPECTED
  diff -u "$scratch/lexer_error.expected" "$scratch/lexer_error-$backend.out"
done

cat > "$scratch/native_types.y" <<'Y'
%{
class ProbeNode
  getter label : String
  getter children : Array(ProbeNode)

  def initialize(@label : String, @children = [] of ProbeNode)
  end
end
%}
%define native.require "../../src/lrama/runtime"
%token NAME : String
%token NUM : Int32
%lexer {
  token NAME /[a-z]+/ string
  token NUM /[0-9]+/ int
  skip /[ ]+/
}
%type start : ProbeNode
%type items : Array(ProbeNode)
%type optional : String?
%%
start: items optional { $$ = ProbeNode.new($2 || "none", $1); };
items: NAME { $$ = [ProbeNode.new($1)]; } | items NAME { $$ = $1 + [ProbeNode.new($2)]; };
optional: %empty { $$ = nil; } | NUM { $$ = $1.to_s; };
%%
["", "10"].each do |suffix|
  input = "alpha beta#{suffix.empty? ? "" : " #{suffix}"}"
  parser = NativeTypes.new
  status = parser.parse(NativeTypesLexer.new(input))
  result = parser.result
  puts "status=#{status} label=#{result.try(&.label)} kids=#{result.try(&.children.map(&.label))}"
end
Y
crystal run src/lrama/main.cr -- "$scratch/native_types.y" -o "$scratch/native_types.cr"
for backend in default logos; do
  flags=()
  if [[ "$backend" == logos ]]; then flags=(-Duse_logos_generated_lexer); fi
  crystal build ${flags[@]+"${flags[@]}"} "$scratch/native_types.cr" -o "$scratch/native_types-$backend"
  "$scratch/native_types-$backend" > "$scratch/native_types-$backend.out"
  cat > "$scratch/native_types.expected" <<'EXPECTED'
status=0 label=none kids=["alpha", "beta"]
status=0 label=10 kids=["alpha", "beta"]
EXPECTED
  diff -u "$scratch/native_types.expected" "$scratch/native_types-$backend.out"
done
echo "Generated lexer error tokens and native Crystal types execute across default and Logos lexer backends."
