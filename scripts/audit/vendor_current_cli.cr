require "../../spec/support/vendor_current_observation"

folder = "temp/vendor-current-cli"
Dir.mkdir_p(folder)
cases = JSON.parse(File.read("spec/fixtures/vendor/current/cases.json")).as_a.select { |entry| entry["name"].as_s.starts_with?("trace ") && entry["name"].as_s.ends_with?("/enabled") }
raise "Missing CLI coverage" unless cases.size == 12
cases.each do |entry|
  ["lalr", "ielr"].each do |mode|
    input = "#{folder}/input.y"
    output = "#{folder}/parser.out"
    File.write(input, entry["text"].as_s)
    File.write(output, "existing output")
    stdout = IO::Memory.new
    stderr = IO::Memory.new
    status = Lrama::CLI.run(["--define=lr.type=#{mode}", "--trace=only-explicit-rules", "-o", output, input], stdout, stderr)
    raise "Native CLI failed: #{entry["name"]}/#{mode}: #{stderr}" unless status == 0
    puts [entry["name"], mode, status, stdout.to_s, stderr.to_s, File.read(output) != "existing output"].to_json
  end
end
