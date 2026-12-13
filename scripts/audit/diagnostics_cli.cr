require "../../spec/support/diagnostics"
root = "temp/diagnostics-cli/paired"
Dir.mkdir_p(root)
input = "#{root}/input.y"
output = "#{root}/parser.out"
JSON.parse(File.read("spec/fixtures/diagnostics/cli.json")).as_a.each do |entry|
  File.write(input, entry["source"].as_s)
  File.write(output, "existing output\n")
  arguments = entry["args"].as_a.map(&.as_s) + ["-o", output, input]
  stdout = IO::Memory.new
  stderr = IO::Memory.new
  status = Lrama::CLI.run(arguments, stdout, stderr)
  puts [entry["name"].as_s, status, stdout.to_s, stderr.to_s, File.read(output) != "existing output\n"].to_json
end
