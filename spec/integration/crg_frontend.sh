#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
export CRYSTAL_CACHE_DIR="${CRYSTAL_CACHE_DIR:-$PWD/.crystal-cache}"
scratch="$PWD/temp/crg-frontend"
mkdir -p "$scratch"

cat > "$scratch/features.crg" <<'CRG'
grammar CrgFeatures
  start document
  locations

  prologue <<<
    class CrgDocument
      getter entries : Array(String)
      getter words : Array(String)
      getter span : Lrama::Runtime::Location?

      def initialize(@entries : Array(String), @words : Array(String), @span : Lrama::Runtime::Location?)
      end
    end

    def track_shift(context : Array(Int32), prefix : String)
      context << prefix.size
    end
  >>>

  tokens do
    skip /[ \t\r\n]+/
    layout /\f/
    fragment LETTER = /[a-z]/
    token WORD : String = /{LETTER}+/
    token NUM : Int32 = /[0-9]+/ do |text|
      text.to_i32
    end
    keywords case_insensitive: BEGIN, END
    keyword SELECT
    symbol_set KEYWORDS = BEGIN, END, SELECT
    lex_prec WORD <~ KEYWORDS
    lex_tie WORD, KEYWORDS
    lex_no_tie BEGIN, END
  end

  precedence do
    left "+"
    precedence :unary
  end

  params do
    common context : Array(Int32)
    parse prefix : String
    lex source_name : String
  end

  hooks do
    after_shift :track_shift
  end

  initial do
    context << 1
  end

  rule document : CrgDocument
    | entries: entry*, "|", words: separated_list(",", WORD) => <<<
        doc = CrgDocument.new(entries, words, @span)
        doc
      >>>
  end

  rule entry : String
    | w: WORD => w + ":" + (@w.try(&.first_column) || -1).to_s
    | n: NUM => "num:" + n.to_s
    | b: BEGIN => b
    | SELECT => <<<
        val = "select"
        val.upcase
      >>>
  end

  @[precedence(:unary)]
  rule unary : String
    | "-", w: WORD => w
  end
end
CRG

crystal run src/lrama/main.cr -- "$scratch/features.crg" -o "$scratch/crg_parser.cr"
cat > "$scratch/driver.cr" <<'CR'
actual_backend = {% if flag?(:use_logos_generated_lexer) %} "logos" {% else %} "default" {% end %}
raise "Generated backend mismatch: #{actual_backend}" unless ARGV.shift? == actual_backend
require "./crg_parser"

ctx = [] of Int32
parser = CrgParser.new(ctx, "pre")
lexer = CrgParserLexer.new("hello 42 begin SELECT | alpha, beta, gamma", ctx, "src")
status = parser.parse(lexer)
document = parser.result
puts "status=#{status} diag=#{parser.diagnostics.size}"
puts "entries=#{document.try(&.entries.inspect)}"
puts "words=#{document.try(&.words.inspect)}"
span = document.try(&.span)
puts "span=#{span.try(&.first_line)}:#{span.try(&.first_column)}-#{span.try(&.last_column)}"
puts "initial=#{ctx.first?} hook=#{ctx.size > 1}"
CR
cat > "$scratch/expected" <<'EXPECTED'
status=0 diag=0
entries=["hello:1", "num:42", "begin", "SELECT"]
words=["alpha", "beta", "gamma"]
span=1:1-43
initial=1 hook=true
EXPECTED

for backend in default logos; do
  flags=()
  if [[ "$backend" == logos ]]; then flags=(-Duse_logos_generated_lexer); fi
  crystal build ${flags[@]+"${flags[@]}"} "$scratch/crg_parser.cr" -o "$scratch/crg_$backend"
  crystal build ${flags[@]+"${flags[@]}"} "$scratch/driver.cr" -o "$scratch/driver_$backend"
  "$scratch/driver_$backend" "$backend" > "$scratch/$backend.out"
  diff -u "$scratch/expected" "$scratch/$backend.out"
done
cat > "$scratch/advanced.crg" <<'CRG'
grammar AdvancedCrg
  start start
  locations

  tokens do
    skip /[ \t\r\n]+/
    token WORD : String = /[a-z]+/
    token NUM : Int32 = /[0-9]+/ do |text|
      text.to_i32
    end
  end

  @[inline]
  rule bang : String
    | w: WORD => w + "!"
  end

  rule pair(item) : String
    | a: item, "-", b: item => a.to_s + "/" + b.to_s
  end

  rule singleton<T>(item : T) : Array(T)
    | x: item => [x]
  end

  rule start : String
    | p: pair(WORD), ":", q: pair(NUM), "=", b: bang, ",", s: singleton(WORD) => "#{p}|#{q}|#{b}|#{@span.try(&.first_line)}|#{s.join}"
  end
end
CRG

crystal run src/lrama/main.cr -- "$scratch/advanced.crg" -o "$scratch/advanced_parser.cr"
cat > "$scratch/advanced_driver.cr" <<'CR'
actual_backend = {% if flag?(:use_logos_generated_lexer) %} "logos" {% else %} "default" {% end %}
raise "Generated backend mismatch: #{actual_backend}" unless ARGV.shift? == actual_backend
require "./advanced_parser"

parser = AdvancedParser.new
status = parser.parse(AdvancedParserLexer.new("foo-bar:1-2=zap,hi"))
puts "status=#{status} result=#{parser.result.inspect}"
CR
cat > "$scratch/advanced.expected" <<'EXPECTED'
status=0 result="foo/bar|1/2|zap!|1|hi"
EXPECTED
for backend in default logos; do
  flags=()
  if [[ "$backend" == logos ]]; then flags=(-Duse_logos_generated_lexer); fi
  crystal build ${flags[@]+"${flags[@]}"} "$scratch/advanced_parser.cr" -o "$scratch/advanced_$backend"
  crystal build ${flags[@]+"${flags[@]}"} "$scratch/advanced_driver.cr" -o "$scratch/advanced_driver_$backend"
  "$scratch/advanced_driver_$backend" "$backend" > "$scratch/advanced_$backend.out"
  diff -u "$scratch/advanced.expected" "$scratch/advanced_$backend.out"
done
cat > "$scratch/state.crg" <<'CRG'
grammar StateCrg
  start start
  tokens do
    skip /[ \t\r\n]+/
    state STRING
    token OPEN : String = /"/ in: INITIAL do |text|
      self.begin(STATE_STRING)
      text
    end
    token CONTENT : String = /[a-z ]+/ in: STRING
    token CLOSE : String = /"/ in: STRING do |text|
      self.begin(STATE_INITIAL)
      text
    end
  end
  rule start : String
    | OPEN, content: CONTENT, CLOSE => content
  end
end
CRG
crystal run src/lrama/main.cr -- "$scratch/state.crg" -o "$scratch/state_parser.cr"
cat > "$scratch/state_driver.cr" <<'CR'
require "./state_parser"
parser = StateParser.new
status = parser.parse(StateParserLexer.new("\"hello world\""))
puts "status=#{status} result=#{parser.result.inspect}"
CR
cat > "$scratch/state.expected" <<'EXPECTED'
status=0 result="hello world"
EXPECTED
crystal build "$scratch/state_parser.cr" -o "$scratch/state_default"
crystal build "$scratch/state_driver.cr" -o "$scratch/state_driver_default"
"$scratch/state_driver_default" > "$scratch/state.out"
diff -u "$scratch/state.expected" "$scratch/state.out"

cat > "$scratch/profile.crg" <<'CRG'
grammar ProfileCrg
  start start
  tokens do
    skip /[ \t]+/
    token ANGLE : String = ">"
    token RSHIFT : String = ">>"
  end
  rule start : String
    | a: ANGLE => a
    | r: RSHIFT => r
  end
end
CRG
crystal run src/lrama/main.cr -- "$scratch/profile.crg" -o "$scratch/profile_parser.cr"
cat > "$scratch/profile_driver.cr" <<'CR'
require "./profile_parser"

def check_profile(symbols : Array(Int32), expected : Int32, input : String) : String
  lexer = ProfileParserLexer.new(input)
  token = lexer.next_token(Lrama::Runtime::TokenProfile.new(symbols))
  "#{token.sym == expected}:#{token.value.inspect}"
end

angle = ProfileParser::YYSYMBOL_ANGLE
shift = ProfileParser::YYSYMBOL_RSHIFT
puts "angle=#{check_profile([angle], angle, ">>")}"
puts "shift=#{check_profile([shift], shift, ">>")}"
puts "both=#{check_profile([angle, shift], shift, ">>")}"
lexer = ProfileParserLexer.new(">>")
normal = lexer.next_token
puts "normal=#{normal.sym == shift}:#{normal.value.inspect}"
CR
cat > "$scratch/profile.expected" <<'EXPECTED'
angle=true:">"
shift=true:">>"
both=true:">>"
normal=true:">>"
EXPECTED
crystal build "$scratch/profile_parser.cr" -o "$scratch/profile_default"
crystal build "$scratch/profile_driver.cr" -o "$scratch/profile_driver_default"
"$scratch/profile_driver_default" > "$scratch/profile.out"
diff -u "$scratch/profile.expected" "$scratch/profile.out"

cat > "$scratch/profile_logos_driver.cr" <<'CR'
require "./profile_parser"
angle = ProfileParser::YYSYMBOL_ANGLE
shift = ProfileParser::YYSYMBOL_RSHIFT
lexer = ProfileParserLexer.new(">>")
normal = lexer.next_token
puts "normal=#{normal.sym == shift}:#{normal.value.inspect}"
begin
  lexer = ProfileParserLexer.new(">>")
  lexer.next_token(Lrama::Runtime::TokenProfile.new([angle]))
  puts "profile=unexpected"
rescue ex
  puts "profile=#{ex.message}"
end
CR
cat > "$scratch/profile_logos.expected" <<'EXPECTED'
normal=true:">>"
profile=Logos generated lexer does not support token profiles
EXPECTED
crystal build -Duse_logos_generated_lexer "$scratch/profile_parser.cr" -o "$scratch/profile_logos"
crystal build -Duse_logos_generated_lexer "$scratch/profile_logos_driver.cr" -o "$scratch/profile_driver_logos"
"$scratch/profile_driver_logos" > "$scratch/profile_logos.out"
diff -u "$scratch/profile_logos.expected" "$scratch/profile_logos.out"

cat > "$scratch/state_profile.crg" <<'CRG'
grammar StateProfileCrg
  start start
  tokens do
    skip /[ \t]+/
    token ANGLE : String = ">"
    token RSHIFT : String = ">>"
  end
  rule start : String
    | a: ANGLE, r: RSHIFT => a + r
    | r: RSHIFT => r
  end
end
CRG
crystal run src/lrama/main.cr -- "$scratch/state_profile.crg" -o "$scratch/state_profile_parser.cr"
cat > "$scratch/state_profile_driver.cr" <<'CR'
require "./state_profile_parser"
parser = StateProfileParser.new
angle = StateProfileParser::YYSYMBOL_ANGLE
shift = StateProfileParser::YYSYMBOL_RSHIFT
start_profile = parser.state_token_profile(0)
puts "start=#{start_profile.includes?(angle)}:#{start_profile.includes?(shift)}"
profiles = (0...parser.yypact.size).map { |state| parser.state_token_profile(state) }
puts "after_angle=#{profiles.any? { |profile| profile.symbols == [shift] }}"
lexer = StateProfileParserLexer.new(">>")
profile_token = lexer.next_token(start_profile)
puts "profile_token=#{profile_token.sym == shift}:#{profile_token.value.inspect}"
parser = StateProfileParser.new
lexer = StateProfileParserLexer.new(">>")
status = parser.parse(lexer)
puts "parse=#{status}:#{parser.result.inspect}"
begin
  parser.state_token_profile(-1)
  puts "invalid=unexpected"
rescue ex
  puts "invalid=#{ex.message}"
end
CR
cat > "$scratch/state_profile.expected" <<'EXPECTED'
start=true:true
after_angle=true
profile_token=true:">>"
parse=0:">>"
invalid=Unknown parser state: -1
EXPECTED
crystal build "$scratch/state_profile_parser.cr" -o "$scratch/state_profile_default"
crystal build "$scratch/state_profile_driver.cr" -o "$scratch/state_profile_driver_default"
"$scratch/state_profile_driver_default" > "$scratch/state_profile.out"
diff -u "$scratch/state_profile.expected" "$scratch/state_profile.out"

cat > "$scratch/state_profile_logos_driver.cr" <<'CR'
require "./state_profile_parser"
parser = StateProfileParser.new
lexer = StateProfileParserLexer.new(">>")
status = parser.parse(lexer)
profile = parser.state_token_profile(0)
puts "parse=#{status}:#{parser.result.inspect}"
puts "start=#{profile.includes?(StateProfileParser::YYSYMBOL_ANGLE)}:#{profile.includes?(StateProfileParser::YYSYMBOL_RSHIFT)}"
CR
cat > "$scratch/state_profile_logos.expected" <<'EXPECTED'
parse=0:">>"
start=true:true
EXPECTED
crystal build -Duse_logos_generated_lexer "$scratch/state_profile_parser.cr" -o "$scratch/state_profile_logos"
crystal build -Duse_logos_generated_lexer "$scratch/state_profile_logos_driver.cr" -o "$scratch/state_profile_driver_logos"
"$scratch/state_profile_driver_logos" > "$scratch/state_profile_logos.out"
diff -u "$scratch/state_profile_logos.expected" "$scratch/state_profile_logos.out"

cat > "$scratch/lookahead.crg" <<'CRG'
grammar LookaheadCrg
  start document
  lr :pslr
  tokens do
    skip /[ \t]+/
    token OPEN : String = "<"
    token ANGLE : String = ">"
    token RSHIFT : String = ">>"
  end
  rule document : String
    | p: prefix_pair => "pair:" + p
    | r: RSHIFT => "shift:" + r
  end
  rule prefix_pair : String
    | o: OPEN, a: ANGLE, b: ANGLE => a + b
  end
end
CRG
crystal run src/lrama/main.cr -- "$scratch/lookahead.crg" -o "$scratch/lookahead_parser.cr"
cat > "$scratch/lookahead_driver.cr" <<'CR'
require "./lookahead_parser"

class ManualLookaheadLexer
  include Lrama::Runtime::Lexer

  def initialize(@tokens : Array(Lrama::Runtime::Token))
    @index = 0
  end

  def next_token : Lrama::Runtime::Token
    token = @tokens[@index]?
    @index += 1
    token || Lrama::Runtime::Token.new(LookaheadParser::YYEOF)
  end
end

parser = LookaheadParser.new
status = parser.parse(LookaheadParserLexer.new("<>>"))
puts "pair=#{status}:#{parser.result.inspect}"

parser = LookaheadParser.new
status = parser.parse(LookaheadParserLexer.new(">>"))
puts "shift=#{status}:#{parser.result.inspect}"

lexer = LookaheadParserLexer.new(">>")
fallback = lexer.next_token_for(Lrama::Runtime::TokenProfile.new([LookaheadParser::YYSYMBOL_OPEN]))
puts "fallback=#{fallback.sym == LookaheadParser::YYSYMBOL_RSHIFT}:#{fallback.value.inspect}"

tokens = [
  Lrama::Runtime::Token.new(LookaheadParser::YYSYMBOL_OPEN, "<"),
  Lrama::Runtime::Token.new(LookaheadParser::YYSYMBOL_ANGLE, ">"),
  Lrama::Runtime::Token.new(LookaheadParser::YYSYMBOL_ANGLE, ">"),
]
parser = LookaheadParser.new
status = parser.parse(ManualLookaheadLexer.new(tokens))
puts "manual=#{status}:#{parser.result.inspect}"
CR
cat > "$scratch/lookahead.expected" <<'EXPECTED'
pair=0:"pair:>>"
shift=0:"shift:>>"
fallback=true:">>"
manual=0:"pair:>>"
EXPECTED
crystal build "$scratch/lookahead_parser.cr" -o "$scratch/lookahead_default"
crystal build "$scratch/lookahead_driver.cr" -o "$scratch/lookahead_driver_default"
"$scratch/lookahead_driver_default" > "$scratch/lookahead.out"
diff -u "$scratch/lookahead.expected" "$scratch/lookahead.out"

cat > "$scratch/lookahead_logos_driver.cr" <<'CR'
require "./lookahead_parser"
parser = LookaheadParser.new
status = parser.parse(LookaheadParserLexer.new(">>"))
puts "shift=#{status}:#{parser.result.inspect}"
CR
cat > "$scratch/lookahead_logos.expected" <<'EXPECTED'
shift=0:"shift:>>"
EXPECTED
crystal build -Duse_logos_generated_lexer "$scratch/lookahead_parser.cr" -o "$scratch/lookahead_logos"
crystal build -Duse_logos_generated_lexer "$scratch/lookahead_logos_driver.cr" -o "$scratch/lookahead_driver_logos"
"$scratch/lookahead_driver_logos" > "$scratch/lookahead_logos.out"
diff -u "$scratch/lookahead_logos.expected" "$scratch/lookahead_logos.out"

cat > "$scratch/pslr.crg" <<'CRG'
grammar PslrCrg
  start document
  lr :pslr
  tokens do
    skip /[ \t]+/
    token OPEN : String = "<"
    token NUMBER : String = "#"
    token A : String = /a/
    token ANGLE : String = ">"
    token RSHIFT : String = ">>"
  end
  rule document : String
    | value: p1 => value
    | value: p2 => value
  end
  rule p1 : String
    | OPEN, value: x, ANGLE => value
  end
  rule p2 : String
    | NUMBER, value: x, RSHIFT => value
  end
  rule x : String
    | A => "x"
  end
end
CRG
crystal run src/lrama/main.cr -- "$scratch/pslr.crg" -o "$scratch/pslr_parser.cr"
cat > "$scratch/pslr_driver.cr" <<'CR'
require "./pslr_parser"
parser = PslrParser.new
status = parser.parse(PslrParserLexer.new("<a>"))
puts "p1=#{status}:#{parser.result.inspect}"
parser = PslrParser.new
status = parser.parse(PslrParserLexer.new("#a>>"))
puts "p2=#{status}:#{parser.result.inspect}"
profiles = (0...parser.yypact.size).map { |state| parser.state_token_profile(state).symbols }
angle = PslrParser::YYSYMBOL_ANGLE
shift = PslrParser::YYSYMBOL_RSHIFT
puts "profiles=#{profiles.count { |profile| profile == [angle] }}:#{profiles.count { |profile| profile == [shift] }}"
CR
cat > "$scratch/pslr.expected" <<'EXPECTED'
p1=0:"x"
p2=0:"x"
profiles=2:2
EXPECTED
for backend in default logos; do
  flags=()
  if [[ "$backend" == logos ]]; then flags=(-Duse_logos_generated_lexer); fi
  crystal build ${flags[@]+"${flags[@]}"} "$scratch/pslr_parser.cr" -o "$scratch/pslr_$backend"
  crystal build ${flags[@]+"${flags[@]}"} "$scratch/pslr_driver.cr" -o "$scratch/pslr_driver_$backend"
  "$scratch/pslr_driver_$backend" > "$scratch/pslr_$backend.out"
  diff -u "$scratch/pslr.expected" "$scratch/pslr_$backend.out"
done

cat > "$scratch/pslr_fallback_driver.cr" <<'CR'
require "./pslr_parser"
parser = PslrParser.new
profile = parser.state_token_profile(0)
fallback_lexer = PslrParserLexer.new("?a")
first = fallback_lexer.next_token_for(profile)
second = fallback_lexer.next_token_for(profile)
puts "fallback=#{first.sym == PslrParser::YYUNDEF}:#{second.sym == PslrParser::YYSYMBOL_A}:#{second.value.inspect}"
longest_lexer = PslrParserLexer.new(">>")
longest = longest_lexer.next_token_for(profile)
puts "longest=#{longest.sym == PslrParser::YYSYMBOL_RSHIFT}:#{longest.value.inspect}"
CR
cat > "$scratch/pslr_fallback.expected" <<'EXPECTED'
fallback=true:true:"a"
longest=true:">>"
EXPECTED
crystal build "$scratch/pslr_fallback_driver.cr" -o "$scratch/pslr_fallback_driver_default"
"$scratch/pslr_fallback_driver_default" > "$scratch/pslr_fallback.out"
diff -u "$scratch/pslr_fallback.expected" "$scratch/pslr_fallback.out"

cat > "$scratch/pslr_scanner.crg" <<'CRG'
grammar PslrScanner
  start start
  lr :pslr
  tokens do
    token C : String = /x/
    token B : String = /x/
    token A : String = /x/
    lex_prec C <- B
    lex_prec B <- A
  end
  rule start : String
    | c: C => c
  end
end
CRG
crystal run src/lrama/main.cr -- "$scratch/pslr_scanner.crg" -o "$scratch/pslr_scanner_parser.cr"
cat > "$scratch/pslr_scanner_driver.cr" <<'CR'
require "./pslr_scanner_parser"
lexer = PslrScannerParserLexer.new("x")
token = lexer.next_token_for(Lrama::Runtime::TokenProfile.new([] of Int32))
puts "fallback=#{token.sym == PslrScannerParser::YYSYMBOL_C}:#{token.value.inspect}"
CR
cat > "$scratch/pslr_scanner.expected" <<'EXPECTED'
fallback=true:"x"
EXPECTED
crystal build "$scratch/pslr_scanner_parser.cr" -o "$scratch/pslr_scanner_parser_default"
crystal build "$scratch/pslr_scanner_driver.cr" -o "$scratch/pslr_scanner_driver_default"
"$scratch/pslr_scanner_driver_default" > "$scratch/pslr_scanner.out"
diff -u "$scratch/pslr_scanner.expected" "$scratch/pslr_scanner.out"

cat > "$scratch/pslr_lac.crg" <<'CRG'
grammar PslrLac
  start start
  lr :pslr
  tokens do
    token A : String = "a"
    token B : String = "b"
    token C : String = "c"
    token D : String = "d"
    token E : String = "e"
    token X : String = "x"
    token F : String = "f"
  end
  params do
    parse counter : Array(Int32)
  end
  rule start : String
    | A, n: n, D => n
    | B, n: n, E => n
    | A, m: m, F => m
    | B, m: m, F => m
  end
  rule n : String
    | C => <<<
        counter << 1
        "c"
      >>>
  end
  rule m : String
    | C, X => "x"
  end
end
CRG
crystal run src/lrama/main.cr -- "$scratch/pslr_lac.crg" -o "$scratch/pslr_lac_parser.cr"
cat > "$scratch/pslr_lac_driver.cr" <<'CR'
actual_backend = {% if flag?(:use_logos_generated_lexer) %} "logos" {% else %} "default" {% end %}
raise "Generated backend mismatch: #{actual_backend}" unless ARGV.shift? == actual_backend
require "./pslr_lac_parser"
invalid_counter = [] of Int32
invalid = PslrLacParser.new(invalid_counter)
status = invalid.parse(PslrLacParserLexer.new("ace"))
puts "invalid=#{status}:#{invalid_counter.size}:#{invalid.diagnostics.map(&.message).join("|")}"
valid_counter = [] of Int32
valid = PslrLacParser.new(valid_counter)
status = valid.parse(PslrLacParserLexer.new("acd"))
puts "valid=#{status}:#{valid_counter.size}:#{valid.result.inspect}"
CR
cat > "$scratch/pslr_lac.expected" <<'EXPECTED'
invalid=1:0:syntax error, expected one of: D, X
valid=0:1:"c"
EXPECTED
for backend in default logos; do
  flags=()
  if [[ "$backend" == logos ]]; then flags=(-Duse_logos_generated_lexer); fi
  crystal build ${flags[@]+"${flags[@]}"} "$scratch/pslr_lac_parser.cr" -o "$scratch/pslr_lac_parser_$backend"
  crystal build ${flags[@]+"${flags[@]}"} "$scratch/pslr_lac_driver.cr" -o "$scratch/pslr_lac_driver_$backend"
  "$scratch/pslr_lac_driver_$backend" "$backend" > "$scratch/pslr_lac_$backend.out"
  diff -u "$scratch/pslr_lac.expected" "$scratch/pslr_lac_$backend.out"
done

cat > "$scratch/precedence.crg" <<'CRG'
grammar PrecedenceCrg
  start start
  lr :pslr
  tokens do
    skip /[ \t]+/
    token ANGLE : String = ">"
    token RSHIFT : String = ">>"
    token OPEN : String = "<"
    token LSHIFT : String = "<<"
    token WORD : String = "if"
    token IDENT : String = /[a-z]+/
    lex_prec ANGLE -s RSHIFT
    lex_prec LSHIFT -< OPEN
    lex_prec WORD <~ IDENT
  end
  rule start : String
    | a: ANGLE => a
    | r: RSHIFT => r
    | o: OPEN => o
    | l: LSHIFT => l
    | w: WORD => w
    | id: IDENT => id
  end
end
CRG
crystal run src/lrama/main.cr -- "$scratch/precedence.crg" -o "$scratch/precedence_parser.cr"
cat > "$scratch/precedence_driver.cr" <<'CR'
require "./precedence_parser"
parser = PrecedenceParser.new
profile = parser.state_token_profile(0)

shortest = PrecedenceParserLexer.new(">>").next_token_for(profile)
puts "shortest=#{shortest.sym == PrecedenceParser::YYSYMBOL_ANGLE}:#{shortest.value.inspect}"
right_wins = PrecedenceParserLexer.new("<<").next_token_for(profile)
puts "right_wins=#{right_wins.sym == PrecedenceParser::YYSYMBOL_OPEN}:#{right_wins.value.inspect}"
identity = PrecedenceParserLexer.new("if").next_token_for(profile)
puts "identity=#{identity.sym == PrecedenceParser::YYSYMBOL_IDENT}:#{identity.value.inspect}"
fallback = PrecedenceParserLexer.new(">>").next_token_for(Lrama::Runtime::TokenProfile.new([] of Int32))
puts "fallback=#{fallback.sym == PrecedenceParser::YYSYMBOL_ANGLE}:#{fallback.value.inspect}"
CR
cat > "$scratch/precedence.expected" <<'EXPECTED'
shortest=true:">"
right_wins=true:"<"
identity=true:"if"
fallback=true:">"
EXPECTED
crystal build "$scratch/precedence_parser.cr" -o "$scratch/precedence_parser_default"
crystal build "$scratch/precedence_driver.cr" -o "$scratch/precedence_driver_default"
"$scratch/precedence_driver_default" > "$scratch/precedence.out"
diff -u "$scratch/precedence.expected" "$scratch/precedence.out"
cat > "$scratch/heredoc.crg" <<'CRG'
grammar HeredocCrg
  start start
  lr :ielr
  tokens do
    token WORD : String = /[a-z]+/ do |text|
      marker = <<-NOTE
      end
      NOTE
      marker.strip == "end" ? text.upcase : text
    end
  end
  rule start : String
    | w: WORD => <<<
        text = <<-TEXT
        >>>
        @w $1
        TEXT
        "#{w}:#{text.strip}"
      >>>
  end
end
CRG
crystal run src/lrama/main.cr -- "$scratch/heredoc.crg" -o "$scratch/heredoc_parser.cr"
cat > "$scratch/heredoc_driver.cr" <<'CR'
actual_backend = {% if flag?(:use_logos_generated_lexer) %} "logos" {% else %} "default" {% end %}
raise "Generated backend mismatch: #{actual_backend}" unless ARGV.shift? == actual_backend
require "./heredoc_parser"
parser = HeredocParser.new
status = parser.parse(HeredocParserLexer.new("hello"))
puts "heredoc=#{status}:#{parser.result.inspect}"
CR
cat > "$scratch/heredoc.expected" <<'EXPECTED'
heredoc=0:"HELLO:>>>\n@w $1"
EXPECTED
for backend in default logos; do
  flags=()
  if [[ "$backend" == logos ]]; then flags=(-Duse_logos_generated_lexer); fi
  crystal build ${flags[@]+"${flags[@]}"} "$scratch/heredoc_parser.cr" -o "$scratch/heredoc_$backend"
  crystal build ${flags[@]+"${flags[@]}"} "$scratch/heredoc_driver.cr" -o "$scratch/heredoc_driver_$backend"
  "$scratch/heredoc_driver_$backend" "$backend" > "$scratch/heredoc_$backend.out"
  diff -u "$scratch/heredoc.expected" "$scratch/heredoc_$backend.out"
done

cat > "$scratch/layout_text.crg" <<'CRG'
grammar LayoutTextCrg
  start start
  tokens do
    layout /[ \t]+/
    token A : String = /[a-z]+/ do |text|
      "#{layout_length}:#{layout_text}#{text}"
    end
  end
  rule start : String
    | a: A, b: A => "#{a}|#{b}"
  end
end
CRG
crystal run src/lrama/main.cr -- "$scratch/layout_text.crg" -o "$scratch/layout_text_parser.cr"
cat > "$scratch/layout_text_driver.cr" <<'CR'
require "./layout_text_parser"
parser = LayoutTextParser.new
status = parser.parse(LayoutTextParserLexer.new("a   b"))
puts "layout_text=#{status}:#{parser.result.inspect}"
CR
cat > "$scratch/layout_text.expected" <<'EXPECTED'
layout_text=0:"0:a|3:   b"
EXPECTED
crystal build "$scratch/layout_text_parser.cr" -o "$scratch/layout_text_parser_default"
crystal build "$scratch/layout_text_driver.cr" -o "$scratch/layout_text_driver_default"
"$scratch/layout_text_driver_default" > "$scratch/layout_text.out"
diff -u "$scratch/layout_text.expected" "$scratch/layout_text.out"

cat > "$scratch/diagnostics.crg" <<'CRG'
grammar DiagnosticsCrg
  start start
  tokens do
    skip /[ \t]+/
    token A : String = "a"
    token B : String = "b"
  end
  rule start : String
    | A => "a"
  end
end
CRG
crystal run src/lrama/main.cr -- "$scratch/diagnostics.crg" -o "$scratch/diagnostics_parser.cr"
cat > "$scratch/diagnostics_driver.cr" <<'CR'
require "./diagnostics_parser"
parser = DiagnosticsParser.new
status = parser.parse(DiagnosticsParserLexer.new("a b"))
diag = parser.diagnostics.first
label = diag.labels.first
puts "status=#{status} diag=#{parser.diagnostics.size} label=#{label.range.begin}:#{label.range.end}:#{label.message}"
puts "---"
puts parser.render_diagnostics("sample.crg").strip
puts "---"
CR
cat > "$scratch/diagnostics.expected" <<'EXPECTED'
status=1 diag=1 label=2:3:unexpected B
---
error: syntax error
  ┌─ sample.crg:1:3
  │
1 │ a b
  │   ^ unexpected B
---
EXPECTED
for backend in default logos; do
  flags=()
  if [[ "$backend" == logos ]]; then flags=(-Duse_logos_generated_lexer); fi
  crystal build ${flags[@]+"${flags[@]}"} "$scratch/diagnostics_parser.cr" -o "$scratch/diagnostics_parser_$backend"
  crystal build ${flags[@]+"${flags[@]}"} "$scratch/diagnostics_driver.cr" -o "$scratch/diagnostics_driver_$backend"
  "$scratch/diagnostics_driver_$backend" > "$scratch/diagnostics_$backend.out"
  diff -u "$scratch/diagnostics.expected" "$scratch/diagnostics_$backend.out"
done

cat > "$scratch/action_diagnostics.crg" <<'CRG'
grammar ActionDiagnosticsCrg
  start start
  locations
  tokens do
    token A : String = "a"
  end
  rule start : String
    | A => <<<
        report_error("invalid A", code: "E100", label: "literal a rejected", note: "use something else", location: @span)
        "a"
      >>>
  end
end
CRG
crystal run src/lrama/main.cr -- "$scratch/action_diagnostics.crg" -o "$scratch/action_diagnostics_parser.cr"
cat > "$scratch/action_diagnostics_driver.cr" <<'CR'
require "./action_diagnostics_parser"
parser = ActionDiagnosticsParser.new
status = parser.parse(ActionDiagnosticsParserLexer.new("a"))
diag = parser.diagnostics.first
label = diag.labels.first?
range = label.try(&.range)
puts "status=#{status} diagnostics=#{parser.diagnostics.size} code=#{diag.code} message=#{diag.message} notes=#{diag.notes.join("|")} label=#{label.try(&.message)} range=#{range.try(&.begin)}:#{range.try(&.end)}"
puts "---"
puts parser.render_diagnostics("action.crg").strip
puts "---"
CR
cat > "$scratch/action_diagnostics.expected" <<'EXPECTED'
status=0 diagnostics=1 code=E100 message=invalid A notes=use something else label=literal a rejected range=0:1
---
error[E100]: invalid A
  ┌─ action.crg:1:1
  │
1 │ a
  │ ^ literal a rejected
  │
  = use something else
---
EXPECTED
crystal build "$scratch/action_diagnostics_parser.cr" -o "$scratch/action_diagnostics_parser_default"
crystal build "$scratch/action_diagnostics_driver.cr" -o "$scratch/action_diagnostics_driver_default"
"$scratch/action_diagnostics_driver_default" > "$scratch/action_diagnostics.out"
diff -u "$scratch/action_diagnostics.expected" "$scratch/action_diagnostics.out"

cat > "$scratch/on_error_reduce.crg" <<'CRG'
grammar OnErrorReduceCrg
  start start
  tokens do
    skip /[ \t]+/
    token A : String = "a"
    token B : String = "b"
    token C : String = "c"
    token BAD : String = "x"
  end
  on_error_reduce x
  rule start : String
    | x, B => "b"
    | x, error, C => "c"
    | A, B => "ab"
  end
  rule x : String
    | A => "x"
  end
end
CRG
sed '/on_error_reduce x/d' "$scratch/on_error_reduce.crg" > "$scratch/on_error_reduce_none.crg"
cat > "$scratch/on_error_reduce_driver.cr" <<'CR'
require "./on_error_reduce_parser"
parser = OnErrorReduceParser.new
status = parser.parse(OnErrorReduceParserLexer.new("a x c"))
puts "status=#{status} result=#{parser.result.inspect} diagnostics=#{parser.diagnostics.size}"
CR
cat > "$scratch/on_error_reduce.expected" <<'EXPECTED'
status=0 result="c" diagnostics=1
EXPECTED
cat > "$scratch/on_error_reduce_none.expected" <<'EXPECTED'
status=1 result=nil diagnostics=2
EXPECTED
for variant in with without; do
  input="$scratch/on_error_reduce.crg"
  expected="$scratch/on_error_reduce.expected"
  if [[ "$variant" == without ]]; then
    input="$scratch/on_error_reduce_none.crg"
    expected="$scratch/on_error_reduce_none.expected"
  fi
  crystal run src/lrama/main.cr -- -e "$input" -o "$scratch/on_error_reduce_parser.cr"
  crystal build "$scratch/on_error_reduce_parser.cr" -o "$scratch/on_error_reduce_parser_$variant"
  crystal build "$scratch/on_error_reduce_driver.cr" -o "$scratch/on_error_reduce_driver_$variant"
  "$scratch/on_error_reduce_driver_$variant" > "$scratch/on_error_reduce_$variant.out"
  diff -u "$expected" "$scratch/on_error_reduce_$variant.out"
done

cat > "$scratch/repair.crg" <<'CRG'
grammar RepairCrg
  start start
  lr :pslr
  prologue <<<
    class RepairBox
      getter text : String
      def initialize(@text : String)
      end
    end
  >>>
  tokens do
    token OBJ : RepairBox = /o/ do |text|
      RepairBox.new(text)
    end
    token NUM : Int32 = /[0-9]+/
  end
  rule start : RepairBox
    | o: OBJ => o
    | n: NUM => RepairBox.new(n.to_s)
  end
end
CRG
crystal run src/lrama/main.cr -- "$scratch/repair.crg" -o "$scratch/repair_parser.cr"
cat > "$scratch/repair_driver.cr" <<'CR'
require "./repair_parser"
class RepairProbe < RepairParser
  def supported?(sym : Int32)
    repair_supported?(sym)
  end
end
probe = RepairProbe.new
puts "repair=#{probe.supported?(RepairParser::YYSYMBOL_OBJ)}:#{probe.supported?(RepairParser::YYSYMBOL_NUM)}"
CR
cat > "$scratch/repair.expected" <<'EXPECTED'
repair=false:true
EXPECTED
crystal build "$scratch/repair_parser.cr" -o "$scratch/repair_parser_default"
crystal build "$scratch/repair_driver.cr" -o "$scratch/repair_driver_default"
"$scratch/repair_driver_default" > "$scratch/repair.out"
diff -u "$scratch/repair.expected" "$scratch/repair.out"

echo "Crystal .crg frontend generated parsers execute across default and Logos lexer backends (stateful lexer default backend, profile scanning default backend, parser-state profiles, profile-aware lookahead, lr :pslr and LAC, heredoc actions, layout-text accumulation, codespan diagnostic spans, action diagnostics, on-error reductions, safe repair flags)."
