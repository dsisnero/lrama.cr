require 'json'
root = File.expand_path(ARGV.fetch(1))
raise 'Unexpected source pin' unless IO.popen(['git', '-C', root, 'rev-parse', 'HEAD'], &:read).strip == '15a5a018d11f59d04503b7591ce716d35f2bb565'
$LOAD_PATH.unshift(File.join(root, 'lib'))
require 'lrama'
require 'lrama/pipeline'

entry = JSON.parse(File.read(ARGV[3] || 'spec/fixtures/vendor/analysis/execution.json')).fetch(Integer(ARGV.fetch(2)))
prologue = <<~GRAMMAR
  %{
  #include <stdio.h>
  static const char *current_input;
  static int input_position;
  %}
  %locations
  %code provides {
  static int yylex(YYSTYPE *value, YYLTYPE *location);
  static void yyerror(YYLTYPE *location, const char *message);
  }
GRAMMAR
mapping = entry['named'] ? (0..3).select { |i| entry['source'].match?(/\bt#{i}\b/) }.map { |i| "if (c == '#{i}') return t#{i};" }.join("\n") : ''
inputs = entry.fetch('inputs').map { |input| "current_input = #{input.dump}; input_position = 0; printf(\"%d\\n\", yyparse());" }.join("\n")
epilogue = <<~CODE
  %%
  static int yylex(YYSTYPE *value, YYLTYPE *location) {
    int c = current_input[input_position];
    location->first_line = location->last_line = 1;
    location->first_column = input_position;
    location->last_column = input_position + (c != 0);
    *value = 0;
    if (!c) return 0;
    input_position++;
    #{mapping}
    return c;
  }
  static void yyerror(YYLTYPE *location, const char *message) { (void)location; (void)message; }
  int main(void) { #{inputs} return 0; }
CODE
grammar = Lrama::Pipeline.new.build_grammar(prologue + entry.fetch('source') + epilogue, 'analysis.y')
states = Lrama::Pipeline.new.compute_states(grammar)
states.states.each { |state| state.reduces = state.reduces.reverse } if entry['shuffled']
File.open(ARGV.fetch(0), 'w') do |output|
  Lrama::Output.new(out: output, output_file_path: ARGV[0], template_name: 'bison/yacc.c',
                    grammar_file_path: 'analysis.y', context: Lrama::Context.new(states), grammar: grammar).render
end
