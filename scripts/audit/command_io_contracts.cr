require "json"
require "../../src/lrama"

ROOT = "temp/command-io-contracts"
TEXT = "%token A\n%%\nstart: A;\n"

private class CommandInput < IO::Memory
  getter events = [] of String

  def initialize(@mode : String, text : String = TEXT)
    super(text.to_slice)
  end

  def gets_to_end : String
    events << "read"
    raise "read failed" if @mode == "read-failure"
    super
  end

  def close : Nil
    events << "close"
    raise "close failed" if @mode == "close-failure"
    super
  end
end

private class IOCommand < Lrama::Command
  getter events = [] of String

  def read_probe
    read_input
  end

  private def read_input : String
    events << "read_input"
    super
  end

  private def build_grammar(text : String)
    events << "build_grammar"
    super
  end

  private def compute_status(grammar : Lrama::Grammar)
    events << "compute_status"
    super
  end

  private def render_output(tables : Lrama::Generator::Crystal::Tables, grammar : Lrama::Grammar)
    events << "render_output"
    super
  end
end

private def outcome(&)
  value = yield
  {false, value, nil}
rescue error
  {true, nil, {error.class.name, error.message, nil, ""}}
end

private def command(input : IO, output : String = "y.tab.cr", skeleton : String = "crystal/parser.ecr")
  options = Lrama::Options.new
  options.y = input
  options.grammar_file = "virtual.y"
  options.outfile = output
  options.skeleton = skeleton
  IOCommand.new(options, IO::Memory.new, IO::Memory.new)
end

Dir.mkdir_p(ROOT)
shared = [] of String
boundaries = [] of String
%w[success read-failure close-failure closed].each do |mode|
  input = CommandInput.new(mode)
  input.close if mode == "closed"
  probe = command(input)
  failed, value, error = outcome { probe.read_probe }
  shared << {"read", mode, failed, value, input.events, input.closed?}.to_json
  boundaries << {"read", mode, error}.to_json if error
end
%w[open closed].each do |mode|
  path = "#{ROOT}/input.y"
  File.write(path, TEXT)
  input = File.open(path)
  input.close if mode == "closed"
  probe = command(input)
  failed, value, error = outcome { probe.read_probe }
  shared << {"file-read", mode, failed, value, input.closed?}.to_json
  boundaries << {"file-read", mode, error}.to_json if error
end
%w[read-failure close-failure grammar-failure render-failure closed-input].each do |name|
  mode = {"grammar-failure" => "success", "render-failure" => "success", "closed-input" => "closed"}[name]? || name
  input = CommandInput.new(mode, name == "grammar-failure" ? "%%\nstart A;\n" : TEXT)
  input.close if mode == "closed"
  output = "#{ROOT}/parser.out"
  File.write(output, "existing output\n")
  probe = command(input, output, name == "render-failure" ? "not-a-template" : "crystal/parser.ecr")
  failed, _, error = outcome { probe.run }
  shared << {"command", name, failed, probe.events, input.events, input.closed?, File.read(output)}.to_json
  boundaries << {"command", name, error}.to_json
end
lines = ARGV.includes?("--boundaries") ? boundaries : shared
if ARGV.includes?("--receipt")
  raise "Native Command IO contracts changed" unless lines == File.read_lines("spec/fixtures/command_io/oracle.jsonl")
  check_id = {% if flag?(:use_logos_lexer) %} "command-io-logos" {% else %} "command-io-native" {% end %}
  puts({version: 1, tests: [{id: check_id, collected: lines.size, executed: lines.size, passed: lines.size, skipped: 0}]}.to_json)
else
  puts lines.join('\n')
end
