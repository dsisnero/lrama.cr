# frozen_string_literal: true
require_relative 'porting_workflow'
root = File.expand_path('..', __dir__)
Dir.chdir(root)
binary = PortingWorkflow.binary(root)
operation = ARGV.shift || 'inventory'
FileUtils.mkdir_p(File.join(root, 'temp/porting'))
stage = File.join('/private/tmp', "lrama-porting-#{Process.uid}-#{Digest::SHA256.hexdigest(File.realpath(root))[0, 16]}")
FileUtils.mkdir_p(stage, mode: 0o700)
raise 'Unsafe verification staging directory' unless File.directory?(stage) && !File.symlink?(stage) && File.stat(stage).uid == Process.uid
config = File.join(root, 'temp/porting/config.json')
configuration = PortingWorkflow.configuration(root, nil, stage)
project = configuration.fetch('inventory').fetch('path')
receipts = configuration.fetch('workflow').fetch('verification').fetch('receipts')
File.write(config, JSON.pretty_generate(configuration) + "\n")
seed = File.join(root, 'plans/inventory/ruby_baseline.json')
run = lambda do |command, *args|
  arguments = command == 'capabilities' ? [] : ['--config', config]
  stdout, stderr, status = Open3.capture3(binary, command, *arguments, *args)
  raise "Porting #{command} failed (#{status.exitstatus}): #{stderr}" unless status.success?
  JSON.parse(stdout).fetch('result')
end
request = File.join(root, 'temp/porting/initialize.json')
if operation == 'preflight'
  capabilities = run.call('capabilities')
  raise 'Missing Porting backend' unless %w[native_discovery typed_extraction sqlite process_verification].all? { |key| capabilities[key] == true }
  toolchain = JSON.parse(File.read('plans/inventory/porting-migration/toolchain.json'))
  grammars = ENV.fetch('PORTING_GRAMMAR_DIR', File.expand_path('../grammars', File.dirname(binary)))
  toolchain.fetch('grammar_sha256').each do |language, expected|
    extension = RUBY_PLATFORM.include?('darwin') ? 'dylib' : 'so'
    path = File.join(grammars, "libtree-sitter-#{language}.#{extension}")
    raise "Untested or missing grammar: #{path}" unless File.file?(path) && Digest::SHA256.file(path).hexdigest == expected
  end
  puts 'Porting native/SQLite/process backends and pinned binary/grammars verified.'
elsif operation == 'inventory'
  plan = File.read(File.join(root, 'plans/parity.md'))
  raise 'Parity roadmap exceeds 200 lines / 16000 bytes' unless plan.lines.size <= 200 && plan.bytesize <= 16_000
  unless File.directory?(project)
    File.write(request, JSON.generate(version: 1, store: 'project', seed: seed, completion: true))
    run.call('initialize', '--request', request)
  end
  unless File.directory?(receipts)
    File.write(request, JSON.generate(version: 1, store: 'receipts'))
    run.call('initialize', '--request', request)
  end
  source = File.join(root, 'lrama')
  _stdout, _stderr, status = Open3.capture3('git', '-C', source, 'diff', '--quiet', 'HEAD', '--')
  raise 'Source baseline drift: vendored tracked files differ from the pinned commit' unless status.success?
  audit = run.call('audit', '--language', 'ruby', '--include-tests')
  fresh = File.join(root, 'temp/porting/discovered.json')
  run.call('baseline', '--language', 'ruby', '--include-tests', '--out', fresh)
  current = JSON.parse(File.read(fresh))
  committed = JSON.parse(File.read(seed))
  raise 'Source baseline drift: review and migrate the pinned manifest' unless current.fetch('baseline') == committed.fetch('baseline')
  raise 'Source scope/kind drift' unless current.fetch('scope') == committed.fetch('scope') && current.fetch('kinds') == committed.fetch('kinds')
  raise 'Source identity drift' unless current.fetch('rows').map { |row| row.fetch('id') } == committed.fetch('rows').map { |row| row.fetch('id') }
  exported = File.join(root, 'temp/porting/export.json')
  run.call('export', '--out', exported)
  raise 'Store differs from committed export; export reviewed ledger changes before continuing' unless JSON.parse(File.read(exported)) == committed
  puts "SQLite inventory passed (#{audit.fetch('rows')} rows; source pin/digest, references and export match)."
  audit.fetch('warnings').each { |warning| warn warning }
else
  # Forward real CLI operations and request schemas; never synthesize completion decisions.
  stdout, stderr, status = Open3.capture3(binary, operation, '--config', config, *ARGV)
  print stdout
  warn stderr unless stderr.empty?
  exit status.exitstatus
end
