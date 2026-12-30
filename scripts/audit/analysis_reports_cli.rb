require 'json'
require 'open3'
require 'fileutils'
require 'rbconfig'
require_relative '../../lrama/lib/lrama'
root = 'temp/analysis-reports-cli/paired'
FileUtils.mkdir_p(root)
input = "#{root}/input.y"
output = "#{root}/parser.out"
default_report = "#{root}/input.output"
explicit_report = "#{root}/chosen.output"
JSON.parse(File.read('spec/fixtures/analysis_reports/cli.json')).each do |entry|
  # Retain the graph for comparison with the ordinary pre-pruning vendor pin.
  File.write(input, entry['source'].sub("%%", "%define lr.keep-unreachable-state true\n%%").gsub('%define lr.type ielr', "%define lr.type #{entry['mode']}"))
  File.write(output, "existing output\n")
  [default_report,explicit_report].each { |path| FileUtils.rm_f(path) }
  args = entry['args'].map { |arg| arg == '--report-file=explicit' ? "--report-file=#{explicit_report}" : arg } + ["--define=lr.type=#{entry['mode']}", '-o', output, input]
  options = Lrama::OptionParser.parse(args.dup)
  selection = [options.report_opts,options.trace_opts,options.report_file]
  options.y.close
  stdout, stderr, status = Open3.capture3(RbConfig.ruby, 'lrama/exe/lrama', *args)
  raise "Unexpected status for #{entry['name']}: #{status.exitstatus}\n#{stderr}" unless status.exitstatus == entry['status']
  reports = [default_report,explicit_report].map { |path| File.exist?(path) ? File.read(path) : nil }
  puts [entry['name'],selection,status.exitstatus,stdout,stderr,reports,File.read(output) != "existing output\n"].to_json
end
