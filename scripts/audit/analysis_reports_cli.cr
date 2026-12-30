require "../../spec/support/analysis_reports"
root = "temp/analysis-reports-cli/paired"
Dir.mkdir_p(root)
input = "#{root}/input.y"
output = "#{root}/parser.out"
default_report = "#{root}/input.output"
explicit_report = "#{root}/chosen.output"
JSON.parse(File.read("spec/fixtures/analysis_reports/cli.json")).as_a.each do |entry|
  # Retain the graph for comparison with the ordinary pre-pruning vendor pin.
  File.write(input, entry["source"].as_s.sub("%%", "%define lr.keep-unreachable-state true\n%%").gsub("%define lr.type ielr", "%define lr.type #{entry["mode"].as_s}"))
  File.write(output, "existing output\n")
  [default_report, explicit_report].each { |path| File.delete(path) if File.exists?(path) }
  arguments = entry["args"].as_a.map(&.as_s).map { |arg| arg == "--report-file=explicit" ? "--report-file=#{explicit_report}" : arg } + ["--define=lr.type=#{entry["mode"].as_s}", "-o", output, input]
  options = Lrama::OptionParser.parse(arguments.dup)
  selection = {options.report_opts, options.trace_opts, options.report_file}
  options.y.close
  stdout = IO::Memory.new
  stderr = IO::Memory.new
  status = Lrama::CLI.run(arguments, stdout, stderr)
  reports = [default_report, explicit_report].map { |path| File.exists?(path) ? File.read(path) : nil }
  puts [entry["name"].as_s, selection, status, stdout.to_s, stderr.to_s, reports, File.read(output) != "existing output\n"].to_json
end
