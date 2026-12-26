#!/usr/bin/env ruby
# Adapter for ydah/lrama 5155ce7's external conformance protocol. This maps syntax
# and instruments native execution; it contains no reference parser/scanner.
require "json"
require "open3"
require "pathname"

exit 3 if ARGV.include?("--canonical") # No native canonical backend yet.
root = File.expand_path("../../..", __dir__)
source, directory = ARGV
directory = File.expand_path(directory)
spec = JSON.parse(File.read(source))
tokens = spec.fetch("tokens")
mapping = tokens.each_with_index.to_h { |t, i| [t.fetch("name"), "#{t["layout"] ? "YYLAYOUT_" : "T"}#{i}"] }
spec.fetch("symbol_sets").each_key.with_index { |name, i| mapping[name] = "SET#{i}" }
mapping["yyall"] = "yyall"
File.write("#{directory}/mapping.json", JSON.pretty_generate(mapping))
patterns = tokens.to_h { |t| [t.fetch("name"), t["pattern"]] }
expand = lambda do |pattern, seen = []|
  pattern.gsub(/\{([A-Za-z_][A-Za-z_0-9]*)\}/) do
    name = Regexp.last_match(1)
    raise "recursive pattern #{name}" if seen.include?(name)
    "(#{expand.call(patterns.fetch(name), seen + [name])})"
  end
end
scanner = ["grammar ConformanceScanner", "  lr :pslr", "  tokens do"]
tokens.each do |token|
  next unless token["pattern"]
  pattern = expand.call(token["pattern"]).gsub(%r{(?<!\\)/}, '\\/')
  scanner << "    token #{mapping.fetch(token["name"])} : String = /#{pattern}/"
end
spec.fetch("symbol_sets").each { |name, members| scanner << "    symbol_set #{mapping.fetch(name)} = #{members.map { |m| mapping.fetch(m) }.join(', ')}" }
spec.fetch("lex_prec").each { |left, op, right| scanner << "    lex_prec #{mapping.fetch(left)} #{op} #{mapping.fetch(right)}" }
%w[lex_tie lex_no_tie].each do |kind|
  spec.fetch(kind).each { |left, right| scanner << "    #{kind} #{mapping.fetch(left)}, #{mapping.fetch(right)}" }
end
scanner.concat(["  end", "  rule dummy : Int32", "    | => 0", "  end", "end"])
File.write("#{directory}/scanner.crg", scanner.join("\n") + "\n")
runtime = Pathname.new("#{root}/src/lrama/runtime").relative_path_from(Pathname.new(directory)).to_s
grammar = ["%define lr.type pslr", "%define parse.lac full", "%define native.require \"#{runtime}\"", "%locations"]
tokens.each { |token| grammar << "%token #{mapping.fetch(token["name"])}" }
spec.fetch("precedence").each { |assoc, names| grammar << "%#{assoc} #{names.map { |n| mapping.fetch(n) }.join(' ')}" }
grammar.concat(["%start #{spec.fetch('start')}", "%%"])
spec.fetch("rules").each do |rule|
  rhs = rule.fetch("rhs")
  values = rhs.each_with_index.filter_map { |name, i| "$#{i + 1}.as(Int32)" if mapping.key?(name) && !name.start_with?("'") }
  prec = rule["prec"] ? " %prec #{mapping.fetch(rule["prec"])}" : ""
  grammar << "#{rule.fetch('lhs')}: #{rhs.map { |s| mapping.fetch(s, s) }.join(' ')}#{prec} { c5_reduce(#{rule.fetch('number')}, [#{values.join(', ')}] of Int32); $$ = nil; };"
end
File.write("#{directory}/grammar.y", grammar.join("\n") + "\n")
native = ENV.fetch("C5_NATIVE", "#{root}/temp/c5-native")
output, status = Open3.capture2e(native, directory)
File.write("#{directory}/native.log", output)
unless status.success?
  File.write("#{directory}/result.json", JSON.generate(status: "crashed", messages: output))
  exit
end
result = JSON.parse(File.read("#{directory}/result.json"))
if result.fetch("status") == "ok"
  numbers = tokens.each_with_index.map { |token, i| "Parser::YYSYMBOL_#{mapping.fetch(token['name'])} => #{i + 1}" }
  names = tokens.each_with_index.map { |token, i| "#{mapping.fetch(token['name']).inspect} => #{i + 1}" }
  rules = tokens.filter_map { |token| mapping.fetch(token['name']) if token['pattern'] }.each_with_index.map { |name, i| "#{i} => #{mapping.invert.fetch(name).then { |original| tokens.index { |t| t['name'] == original } + 1 }}" }
  driver = File.read("#{__dir__}/driver.cr.in")
    .gsub("@NUMBERS@", numbers.join(', ')).gsub("@NAMES@", names.join(', ')).gsub("@RULES@", rules.join(', '))
  File.write("#{directory}/driver.cr", driver)
  output, status = Open3.capture2e("crystal", "build", "#{directory}/driver.cr", "-o", "#{directory}/run")
  File.write("#{directory}/build.log", output)
  if status.success?
    result["parser"] = ["#{directory}/run"]
  else
    result["status"] = "crashed"
    result["messages"] = output
  end
  File.write("#{directory}/result.json", JSON.pretty_generate(result))
end
