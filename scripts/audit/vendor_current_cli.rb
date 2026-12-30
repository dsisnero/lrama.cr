require 'json'
require 'open3'
require 'fileutils'
require 'rbconfig'
require 'stringio'
root = File.expand_path(ARGV.fetch(0))
raise 'Unexpected source pin' unless IO.popen(['git', '-C', root, 'rev-parse', 'HEAD'], &:read).strip == '15a5a018d11f59d04503b7591ce716d35f2bb565'
require File.join(root, 'lib/lrama')
folder = 'temp/vendor-current-cli'
FileUtils.mkdir_p(folder)
cases = JSON.parse(File.read('spec/fixtures/vendor/current/cases.json')).select { |entry| entry['name'].start_with?('trace ') && entry['name'].end_with?('/enabled') }
raise 'Missing CLI coverage' unless cases.size == 12
cases.each do |entry|
  ['lalr', 'ielr'].each do |mode|
    input = "#{folder}/input.y"
    output = "#{folder}/parser.out"
    File.write(input, entry.fetch('text'))
    File.write(output, 'existing output')
    stdout, stderr, status = Open3.capture3(RbConfig.ruby, File.join(root, 'exe/lrama'), "--define=lr.type=#{mode}", '--trace=only-explicit-rules', '-o', output, input)
    raise "Source CLI failed: #{entry['name']}/#{mode}: #{stderr}" unless status.success?
    # The source CLI flag maps to :only_explicit_rules, which its Tracer ignores.
    # Retain that vanilla observation; derive intended native alias output from
    # the actual source Pipeline/Tracer API with its supported :only_explicit key.
    raise 'Source CLI alias behavior changed' unless stderr.empty?
    trace = StringIO.new
    tracer = Lrama::Tracer.new(trace, only_explicit: true)
    pipeline = Lrama::Pipeline.new(define: {'lr.type' => mode}, tracer: tracer)
    grammar = pipeline.build_grammar(entry.fetch('text'), input)
    pipeline.compute_states(grammar)
    tracer.trace(grammar)
    puts [entry['name'], mode, status.exitstatus, stdout, stderr, File.read(output) != 'existing output', trace.string].to_json
  end
end
