require "../../spec/support/vendor_warning_observation"

folder = "temp/vendor-warnings-cli"
Dir.mkdir_p(folder)
names = ["explicit empty control", "implicit empty control", "shift conflict", "counterexamples multiple lookaheads", "redeclaration warnings=False none=False", "inline handlers enabled=True", "inline midrule enabled=True"]
cases = JSON.parse(File.read("spec/fixtures/vendor/warnings/cases.json")).as_a.select { |entry| names.includes?(entry["name"].as_s) }
raise "Missing CLI cases" unless cases.size == 7
cases.each do |entry|
  [[] of String, ["-W"], ["-Wnone"], ["-Wcex"], ["-Wnone,cex"], ["-Wcex,no-cex"], ["-Wnone", "-Wall"]].each do |args|
    ["lalr", "ielr"].each do |mode|
      input = "#{folder}/input.y"
      output = "#{folder}/parser.out"
      File.write(input, entry["text"].as_s)
      File.write(output, "existing output")
      stdout = IO::Memory.new
      stderr = IO::Memory.new
      status = Lrama::CLI.run(["--define=lr.type=#{mode}"] + args + ["-o", output, input], stdout, stderr)
      raise "Native CLI failed: #{entry["name"]}: #{stderr}" unless status == 0
      puts [entry["name"], args, mode, status, stdout.to_s, stderr.to_s, File.read(output) != "existing output"].to_json
    end
  end
end
