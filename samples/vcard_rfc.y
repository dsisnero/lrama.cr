/*
 * RFC6350-style vCard parser sample for lrama Crystal output.
 * Tokenization is modeled after a Logos-based parser.
 *
 * Usage:
 *   crystal run src/lrama/main.cr -- samples/vcard_rfc.y -o samples/vcard_rfc_parser.cr
 *   crystal build samples/vcard_rfc_parser.cr -o temp/vcard_rfc_parser
 *   cat samples/vcard_input.vcf | temp/vcard_rfc_parser
 */

%{
require "../src/lrama/runtime"
%}

%token BEGIN_CARD END_CARD
%token TIME_ZONE GEO PROPERTY_NAME EXTENSION_NAME PARAMETER_KEY
%token PARAMETER_DELIMITER DOUBLE_QUOTE VALUE_DELIMITER PROPERTY_DELIMITER
%token FOLDED_LINE ESCAPED_COMMA ESCAPED_SEMICOLON ESCAPED_BACKSLASH ESCAPED_NEWLINE
%token NEWLINE WHITESPACE TEXT

%locations

%lexer {
  token BEGIN_CARD /BEGIN:VCARD/
  token END_CARD /END:VCARD/

  token TIME_ZONE "TZ" string
  token GEO "GEO" string

  token PROPERTY_NAME /([A-Za-z0-9-]+\.)?(SOURCE|KIND|FN|N|NICKNAME|PHOTO|BDAY|ANNIVERSARY|GENDER|ADR|TEL|EMAIL|IMPP|LANG|TITLE|ROLE|LOGO|ORG|MEMBER|RELATED|CATEGORIES|NOTE|PRODID|REV|SOUND|UID|CLIENTPIDMAP|URL|KEY|FBURL|CALADRURI|CALURI|XML|VERSION|X-[A-Za-z0-9-]+)/ string
  token EXTENSION_NAME /X-[A-Za-z0-9-]+/ string
  token PARAMETER_KEY /(LANGUAGE|VALUE|PREF|ALTID|PID|TYPE|MEDIATYPE|CALSCALE|SORT-AS|CHARSET|LABEL|ENCODING)/ string

  token PARAMETER_DELIMITER /;/
  token DOUBLE_QUOTE /"/
  token VALUE_DELIMITER /=/
  token PROPERTY_DELIMITER /:/

  token FOLDED_LINE /\r?\n( |\t)/
  token ESCAPED_COMMA /\\,/
  token ESCAPED_SEMICOLON /\\;/
  token ESCAPED_BACKSLASH /[\\][\\]/
  token ESCAPED_NEWLINE /\\[nN]/

  token NEWLINE /\r?\n/
  token WHITESPACE /[ \t]/ string
  token TEXT /./ string
}

%%

cards: card
     | cards card
     ;

leading_newlines: /* empty */
                | leading_newlines NEWLINE
                ;

trailing_newlines: /* empty */
                 | trailing_newlines NEWLINE
                 ;

card: leading_newlines begin_line content_lines end_line trailing_newlines
    ;

begin_line: BEGIN_CARD NEWLINE
            {
              start_card
            }
          ;

end_line: END_CARD
          {
            validate_card
            finish_card
          }
        ;

content_lines: /* empty */
             | content_lines content_line
             ;

content_line: raw_line NEWLINE
              {
                process_content_line(as_s($1))
              }
            | NEWLINE
            ;

raw_line: raw_piece
        | raw_line raw_piece
          {
            $$ = as_s($1) + as_s($2)
          }
        ;

raw_piece: PROPERTY_NAME       { $$ = as_s($1) }
         | EXTENSION_NAME      { $$ = as_s($1) }
         | PARAMETER_KEY       { $$ = as_s($1) }
         | TIME_ZONE           { $$ = "TZ" }
         | GEO                 { $$ = "GEO" }
         | PARAMETER_DELIMITER { $$ = ";" }
         | DOUBLE_QUOTE        { $$ = "\"" }
         | VALUE_DELIMITER     { $$ = "=" }
         | PROPERTY_DELIMITER  { $$ = ":" }
         | FOLDED_LINE         { $$ = "" }
         | ESCAPED_COMMA       { $$ = "," }
         | ESCAPED_SEMICOLON   { $$ = ";" }
         | ESCAPED_BACKSLASH   { $$ = "\\" }
         | ESCAPED_NEWLINE     { $$ = "\n" }
         | WHITESPACE          { $$ = as_s($1) }
         | TEXT                { $$ = as_s($1) }
         ;

%%

class VcardRfcParser
  getter cards : Array(Hash(String, Array(String)))

  def initialize
    super
    @cards = [] of Hash(String, Array(String))
    @current = Hash(String, Array(String)).new { |h, k| h[k] = [] of String }
  end

  def as_s(value : Lrama::Runtime::Value) : String
    case value
    when String
      value
    when Slice(UInt8)
      String.new(value)
    when Nil
      ""
    else
      value.to_s
    end
  end

  def start_card
    @current = Hash(String, Array(String)).new { |h, k| h[k] = [] of String }
  end

  def process_content_line(line : String)
    stripped = line.strip
    return if stripped.empty?

    key_part, value_part = stripped.split(":", 2)
    return unless value_part

    key = key_part.split(";", 2).first.upcase
    @current[key] << value_part
  end

  def finish_card
    @cards << @current
  end

  def validate_card
    version = @current["VERSION"]?.try(&.first?)
    return if version == "3.0" || version == "4.0"
    raise "Unsupported or missing VERSION"
  end

  def dump
    @cards.each_with_index do |card, index|
      puts "vCard ##{index + 1}"
      card.each do |key, values|
        values.each { |value| puts "#{key}: #{value}" }
      end
    end
  end
end

if PROGRAM_NAME.ends_with?("vcard_rfc_parser")
  input = STDIN.gets_to_end
  parser = VcardRfcParser.new
  lexer = VcardRfcParserLexer.new(input)
  result = parser.parse(lexer)
  if result == 0 && !parser.cards.empty?
    parser.dump
  else
    STDERR.puts "parse error"
    exit 1
  end
end
