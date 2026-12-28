require "json"
require "../../src/lrama"

scratch = "temp/command-class-names-native"
Dir.mkdir_p(scratch)
input = "#{scratch}/input.y"
File.write(input, "%token A\n%%\nstart: A;\n")
lines = JSON.parse(File.read("spec/fixtures/command_class_names/cases.json")).as_a.map do |item|
  filename = item["file"].as_s
  output = "#{scratch}/#{filename}"
  stdout = IO::Memory.new
  stderr = IO::Memory.new
  value = Lrama::Command.new(["-o", output, input], stdout, stderr).run
  raise "Unexpected output for #{filename}" unless stdout.empty? && stderr.empty?
  expected = "class #{item["class"].as_s} <"
  raise "Wrong parser class for #{filename}" unless File.read(output).includes?(expected)
  {filename, value.nil?, File.size(output) > 0}.to_json
end
if ARGV.includes?("--receipt")
  raise "Native filename contracts changed" unless lines == File.read_lines("spec/fixtures/command_class_names/oracle.jsonl")
  check_id = {% if flag?(:use_logos_lexer) %} "class-names-logos" {% else %} "class-names-native" {% end %}
  puts({version: 1, tests: [{id: check_id, collected: lines.size, executed: lines.size, passed: lines.size, skipped: 0}]}.to_json)
else
  puts lines.join('\n')
end
