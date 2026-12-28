require "json"
require "../../src/lrama"

scratch = "temp/semantic-names-native"
Dir.mkdir_p(scratch)
input = "#{scratch}/input.y"
lines = JSON.parse(File.read("spec/fixtures/command_semantic_names/cases.json")).as_a.map do |item|
  types = item["types"].as_a.map(&.as_s)
  text = "%token A\n%type <#{types.first}> start\n"
  types.skip(1).each_with_index { |name, index| text += "%token <#{name}> EXTRA#{index}\n" }
  text += "%lexer {\n token A \"a\"\n}\n" unless item["lexer"]?.try(&.as_bool) == false
  text += "%%\nstart: A;\n"
  File.write(input, text)
  filename = item["file"].as_s
  output = "#{scratch}/#{filename}"
  stdout = IO::Memory.new
  stderr = IO::Memory.new
  value = Lrama::Command.new(["-o", output, input], stdout, stderr).run
  raise "Unexpected output" unless stdout.empty? && stderr.empty?
  raise "Wrong parser name" unless File.read(output).includes?("class #{item["expected"].as_s} <")
  {item["id"].as_s, filename, value.nil?, File.size(output) > 0}.to_json
end
if ARGV.includes?("--receipt")
  raise "Native semantic naming contract changed" unless lines == File.read_lines("spec/fixtures/command_semantic_names/oracle.jsonl")
  check_id = {% if flag?(:use_logos_lexer) %} "semantic-names-logos" {% else %} "semantic-names-native" {% end %}
  puts({version: 1, tests: [{id: check_id, collected: lines.size, executed: lines.size, passed: lines.size, skipped: 0}]}.to_json)
else
  puts lines.join('\n')
end
