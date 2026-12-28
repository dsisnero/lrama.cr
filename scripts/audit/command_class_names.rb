require 'json'
require 'fileutils'
source = File.expand_path(ARGV.fetch(0, 'lrama'))
require File.join(source, 'lib/lrama')
scratch = 'temp/command-class-names-source'
FileUtils.mkdir_p(scratch)
input = File.join(scratch, 'input.y')
File.write(input, "%token A\n%%\nstart: A;\n")
lines = JSON.parse(File.read('spec/fixtures/command_class_names/cases.json')).map do |item|
  output = File.join(scratch, item.fetch('file').sub(/\.cr\z/, '.c'))
  value = Lrama::Command.new(['-o', output, input]).run
  [item.fetch('file'), value.nil?, File.size(output) > 0].to_json
end
if ARGV.include?('--receipt')
  abort 'Source filename contracts changed' unless lines == File.readlines('spec/fixtures/command_class_names/oracle.jsonl', chomp: true)
  puts JSON.generate(version: 1, tests: [{id: 'class-names-source', collected: lines.size, executed: lines.size, passed: lines.size, skipped: 0}])
else
  puts lines
end
