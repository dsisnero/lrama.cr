require 'json'
require 'fileutils'
require File.expand_path('lib/lrama', ARGV.fetch(0, 'lrama'))

root = 'temp/cli-lifecycle/stdin-probe'
FileUtils.mkdir_p(root)
grammar_path = "#{root}/grammar.y"
File.write(grammar_path, "%token A\n%%\nstart: A;\n")
output_path = "#{root}/parser.c"

File.write(output_path, "existing output\n")
status = begin
  Lrama::Command.new(['-o', output_path, grammar_path]).run
  0
rescue SystemExit => e
  e.status
end
puts ['file-mode', status, File.read(output_path) != "existing output\n", STDIN.closed?].to_json

File.write(output_path, "existing output\n")
STDIN.reopen(File.open(grammar_path))
status = begin
  Lrama::Command.new(['-o', output_path, '-', 'virtual.y']).run
  0
rescue SystemExit => e
  e.status
end
puts ['named-stdin', status, File.read(output_path) != "existing output\n", STDIN.closed?].to_json
