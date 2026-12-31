require 'json'
require 'open3'
require 'fileutils'
require 'rbconfig'
source = ARGV[0] ? File.expand_path(ARGV[0]) : 'lrama'
root = 'temp/diagnostics-cli/paired'
FileUtils.mkdir_p(root)
input = "#{root}/input.y"
output = "#{root}/parser.out"
JSON.parse(File.read('spec/fixtures/diagnostics/cli.json')).each do |entry|
  File.write(input, entry['source'])
  File.write(output, "existing output\n")
  stdout, stderr, status = Open3.capture3(RbConfig.ruby, File.join(source, 'exe/lrama'), *entry['args'], '-o', output, input)
  raise "Unexpected source status for #{entry['name']}: #{status.exitstatus}\n#{stderr}" unless status.exitstatus == entry['status']
  puts [entry['name'], status.exitstatus, stdout, stderr, File.read(output) != "existing output\n"].to_json
end
