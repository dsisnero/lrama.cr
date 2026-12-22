require "json"
require "../../src/lrama"

root = "temp/cli-lifecycle/stdin-probe"
Dir.mkdir_p(root)
grammar_path = "#{root}/grammar.y"
File.write(grammar_path, "%token A\n%%\nstart: A;\n")
output_path = "#{root}/parser.cr"

File.write(output_path, "existing output\n")
stdout = IO::Memory.new
stderr = IO::Memory.new
status = Lrama::CLI.run(["-o", output_path, grammar_path], stdout, stderr)
puts({"file-mode", status, File.read(output_path) != "existing output\n", STDIN.closed?}.to_json)

File.write(output_path, "existing output\n")
STDIN.reopen(File.open(grammar_path))
stdout = IO::Memory.new
stderr = IO::Memory.new
status = Lrama::CLI.run(["-o", output_path, "-", "virtual.y"], stdout, stderr)
puts({"named-stdin", status, File.read(output_path) != "existing output\n", STDIN.closed?}.to_json)
