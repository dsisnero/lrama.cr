# frozen_string_literal: true
# Read-only migration replay. Never rewrites the preserved original regex inputs.
require 'json'
require 'open3'
require 'fileutils'
require 'digest'
require 'time'
require 'rbconfig'
require 'ripper'

ROOT = File.expand_path('../..', __dir__)
Dir.chdir(ROOT)
requested_binary = ENV.fetch('PORTING_BIN', 'porting')
BINARY = if requested_binary.include?(File::SEPARATOR)
           File.expand_path(requested_binary)
         else
           ENV.fetch('PATH', '').split(File::PATH_SEPARATOR).map { |dir| File.join(dir, requested_binary) }
              .find { |path| File.file?(path) && File.executable?(path) }
         end
abort 'Set PORTING_BIN to a verified compatible release or tested full local build' unless BINARY && File.executable?(BINARY)
SCRATCH = File.join(ROOT, 'temp', 'porting-readiness', "#{Time.now.utc.strftime('%Y%m%dT%H%M%S')}-#{Process.pid}")
FileUtils.mkdir_p(SCRATCH)
LEDGERS = {
  'declarations' => File.join(ROOT, 'plans/inventory/ruby_port_inventory.tsv'),
  'tests' => File.join(ROOT, 'plans/inventory/ruby_test_parity.tsv')
}.freeze
LEDGER_HASHES = LEDGERS.transform_values { |path| Digest::SHA256.file(path).hexdigest }.freeze

# Every operation keeps the unmodified CLI envelope for independent inspection.
def command(name, *args)
  stdout, stderr, status = Open3.capture3(BINARY, *args)
  File.write(File.join(SCRATCH, "#{name}.stdout.json"), stdout)
  File.write(File.join(SCRATCH, "#{name}.stderr.json"), stderr)
  envelope = JSON.parse(status.success? ? stdout : stderr)
  { 'exit' => status.exitstatus, 'data' => envelope[status.success? ? 'result' : 'error'] }
end

def write_json(name, value)
  path = File.join(SCRATCH, name)
  File.write(path, JSON.pretty_generate(value) + "\n")
  path
end

def config(store)
  { 'version' => 1, 'source_root' => File.join(ROOT, 'lrama'), 'target_root' => ROOT,
    'inventory' => { 'format' => 'sqlite', 'path' => File.join(SCRATCH, store) } }
end

def counts(rows, key)
  rows.each_with_object(Hash.new(0)) { |row, result| result[row.fetch(key)] += 1 }.sort.to_h
end

help, help_error, help_status = Open3.capture3(BINARY, '--help')
File.write(File.join(SCRATCH, 'help.txt'), help + help_error)
required_options = %w[--import-map --report --require-complete --dry-run]
abort 'Selected porting binary lacks the strict import workflow; resolve a compatible release' unless
  help_status.success? && required_options.all? { |option| help.include?(option) }
capabilities = command('capabilities', 'capabilities')
raise 'CLI lacks full native/SQLite capabilities' unless capabilities['exit'].zero? &&
  %w[native_discovery typed_extraction sqlite].all? { |key| capabilities['data'][key] == true }

configuration = config('project')
config_path = write_json('porting.json', configuration)
seed = File.join(SCRATCH, 'full.json')
full = command('full', 'baseline', '--config', config_path, '--language', 'ruby', '--include-tests', '--out', seed)
raise "Full-scope discovery failed: #{full['data']['code']}" unless full['exit'].zero?
rows = JSON.parse(File.read(seed)).fetch('rows')
raise 'Full-scope discovery returned no declarations/tests' if rows.empty?
summary = { 'schema_version' => 3, 'checked_at' => Time.now.utc.iso8601,
            'source_revision' => Open3.capture2('git', '-C', 'lrama', 'rev-parse', 'HEAD').first.strip,
            'binary_sha256' => Digest::SHA256.file(BINARY).hexdigest,
            'capabilities' => capabilities['data'], 'strict_import_options' => required_options,
            'full_scope' => { 'rows' => rows.size, 'kinds' => counts(rows.map { |row| row['subject'] }, 'kind'),
                              'warnings' => full['data'].fetch('warnings', []) } }
manifest_path = File.join(File.dirname(BINARY), 'porting-manifest.json')
summary['binary_release'] = JSON.parse(File.read(manifest_path)).fetch('version') if File.file?(manifest_path)
raise 'Constants or lexical test occurrences were lost' unless %w[constant test].all? do |kind|
  summary['full_scope']['kinds'].fetch(kind, 0).positive?
end

# Preserve provider diagnostics and the explicit source-occurrence/runtime boundary.
configuration['native'] = {
  'parser' => 'tree-sitter',
  'registrations' => [{ 'extension' => '.rb', 'logical_language' => 'ruby', 'grammar_language' => 'ruby' }],
  'grammar_directories' => { 'ruby' => ENV.fetch('PORTING_GRAMMAR_DIR', File.join(File.dirname(BINARY), 'grammars')) },
  'scope' => { 'root' => 'source', 'language' => 'ruby', 'include_paths' => ['.'], 'exclude_patterns' => [] }
}
discover_config = write_json('discover-config.json', configuration)
discovered = command('discover', 'discover', '--config', discover_config)
raise 'Configured discovery failed' unless discovered['exit'].zero?
data = discovered['data']
reports = data.fetch('test_reports')
partial_reports = reports.reject { |report| report['status'] == 'ok' }
summary['source_inventory'] = data.slice('parser_mode', 'test_inventory', 'runtime_test_coverage_complete')
summary['source_inventory']['provider_reports'] = reports.size
summary['source_inventory']['partial_reports'] = partial_reports.size
summary['source_inventory']['runtime_rspec_partial_reports'] = partial_reports.count do |report|
  report.fetch('providers').any? { |provider| provider.fetch('descriptor').fetch('id') == 'chiasmus.rspec' && provider['status'] != 'ok' }
end
summary['source_inventory']['source_projection_diagnostics'] = partial_reports.flat_map do |report|
  report.fetch('providers').select { |provider| provider.fetch('descriptor').fetch('id') == 'chiasmus.native.ruby.source' }
        .flat_map { |provider| provider.fetch('diagnostics', []) }
end
summary['source_inventory']['diagnostics'] = counts(partial_reports.flat_map do |report|
  report.fetch('providers').flat_map { |provider| provider.fetch('diagnostics', []) }
end, 'code')
raise 'Ruby source-occurrence boundary is absent' unless data['test_inventory'] == 'source_occurrences' &&
  data['runtime_test_coverage_complete'] == false

review_dir = File.join(ROOT, 'plans/inventory/porting-migration')
verified, verify_errors, verify_status = Open3.capture3(RbConfig.ruby, File.join(ROOT, 'scripts/audit/verify_import_maps.rb'), SCRATCH)
File.write(File.join(SCRATCH, 'identity-review.stdout.json'), verified)
File.write(File.join(SCRATCH, 'identity-review.stderr.txt'), verify_errors)
raise 'Reviewed identity data is stale or invalid' unless verify_status.success?
summary['identity_review'] = JSON.parse(verified)
summary['imports'] = {}
LEDGERS.each do |name, ledger|
  report_path = File.join(SCRATCH, "#{name}-import-review.json")
  output = File.join(SCRATCH, "#{name}-original-merged.json")
  File.write(output, "existing manifest sentinel\n")
  imported = command("#{name}-import", 'import', '--config', config_path, '--baseline', seed, '--tsv', ledger,
                     '--import-map', File.join(review_dir, "#{name}-import-map.json"), '--out', output,
                     '--report', report_path, '--require-complete', '--dry-run')
  raise 'Original dry run changed output bytes' unless File.read(output) == "existing manifest sentinel\n"
  raise 'Unexpected original import failure' unless imported['exit'].zero? || imported['data']['code'] == 'import_incomplete'
  result = JSON.parse(File.read(report_path)).fetch('result')
  summary['imports'][name] = result.slice('legacy_rows', 'matched', 'updated', 'migration_complete', 'untransferred_by_status')
end
summary['reviewed_imports'] = {}
%w[declarations tests combined].each do |name|
  report_path = File.join(SCRATCH, "reviewed-#{name}-import-review.json")
  output = File.join(SCRATCH, "reviewed-#{name}-merged.json")
  File.write(output, "existing manifest sentinel\n")
  imported = command("reviewed-#{name}-import", 'import', '--config', config_path, '--baseline', seed,
                     '--tsv', File.join(review_dir, "reviewed-#{name}.tsv"),
                     '--import-map', File.join(review_dir, 'reviewed-tests-import-map.json'),
                     '--out', output, '--report', report_path, '--require-complete', '--dry-run')
  raise 'Reviewed dry run changed output bytes' unless File.read(output) == "existing manifest sentinel\n"
  result = JSON.parse(File.read(report_path)).fetch('result')
  raise "Reviewed #{name} import incomplete" unless imported['exit'].zero? && result.fetch('migration_complete') && result.fetch('untransferred_by_status').empty?
  summary['reviewed_imports'][name] = result.slice('legacy_rows', 'matched', 'updated', 'migration_complete', 'untransferred_by_status')
end
# Publish only the fully reviewed combined candidate in this isolated scratch project.
merged = File.join(SCRATCH, 'merged.json')
published = command('publish-candidate', 'import', '--config', config_path, '--baseline', seed,
                    '--tsv', File.join(review_dir, 'reviewed-combined.tsv'),
                    '--import-map', File.join(review_dir, 'reviewed-tests-import-map.json'), '--out', merged,
                    '--report', File.join(SCRATCH, 'published-import-review.json'), '--require-complete')
raise 'Complete candidate publication failed' unless published['exit'].zero?
request = write_json('init.json', { 'version' => 1, 'store' => 'project', 'seed' => merged })
raise 'Candidate initialization failed' unless command('initialize', 'initialize', '--config', config_path, '--request', request)['exit'].zero?
audit = command('audit', 'audit', '--config', config_path, '--language', 'ruby', '--include-tests')
raise 'Imported candidate audit failed' unless audit['exit'].zero? && audit['data']['ok']
export_path = File.join(SCRATCH, 'export.json')
exported = command('export', 'export', '--config', config_path, '--out', export_path)
merged_rows = JSON.parse(File.read(merged)).fetch('rows')
raise 'SQLite export changed imported decisions' unless exported['exit'].zero? && JSON.parse(File.read(export_path)).fetch('rows') == merged_rows
summary['sqlite'] = { 'seed' => 'reviewed_combined_legacy_decisions', 'audit_rows' => audit['data']['rows'],
                      'export_preserves_rows' => true,
                      'status_counts' => counts(merged_rows.map { |row| row.fetch('decision') }, 'recorded_status') }
rules = File.join(SCRATCH, 'rules.yml')
File.write(rules, "version: 1\nsource_language: ruby\ntarget_language: crystal\nmatch_owner: true\nmatch_inherited: false\n")
reconciliation = File.join(SCRATCH, 'reconciliation')
reconciled = command('reconcile', 'reconcile', '--typed', '--config', config_path, '--source-language', 'ruby',
                     '--include-tests', '--target-include', 'src', '--rules', rules, '--out', reconciliation)
raise 'Full-source reconciliation failed' unless reconciled['exit'].zero?
data = reconciled['data']
raise 'Reconciliation did not assess source declarations' unless %w[analyzed partial].include?(data['status'])
summary['reconciliation'] = { 'status' => data['status'], 'source_mode' => 'discovery_only',
                              'ruby_callable_surfaces_available' => false,
                              'mappings' => counts(data.fetch('mappings'), 'status'),
                              'diagnostics' => counts(data.fetch('diagnostics'), 'code') }
%w[source target].each do |side|
  entities = JSON.parse(File.read(File.join(reconciliation, "#{side}.entities.json"))).fetch('entities')
  raise "Empty #{side} snapshot" if entities.empty?
  summary['reconciliation']["#{side}_entities"] = entities.size
end

# Reproduce lexical provider gaps separately from runtime eval-string boundaries.
fixture = File.join(ROOT, 'spec/fixtures/porting_inventory/coverage.rb')
probe_source = File.join(SCRATCH, 'provider-source')
FileUtils.mkdir_p(probe_source)
FileUtils.cp(fixture, File.join(probe_source, 'coverage.rb'))
probe_configuration = config('provider-project')
probe_configuration['source_root'] = probe_source
probe_config = write_json('provider-config.json', probe_configuration)
probe_manifest = File.join(SCRATCH, 'provider-baseline.json')
probe = command('provider-baseline', 'baseline', '--config', probe_config, '--language', 'ruby', '--out', probe_manifest)
raise 'Provider fixture discovery failed' unless probe['exit'].zero?
lexical_definitions = 0
walk = lambda do |node|
  next unless node.is_a?(Array)
  lexical_definitions += 1 if %i[def defs].include?(node[0])
  node.each { |child| walk.call(child) if child.is_a?(Array) }
end
probe_tree = Ripper.sexp(File.read(fixture))
raise 'Provider fixture Ruby parsing failed' unless probe_tree
walk.call(probe_tree)
probe_rows = JSON.parse(File.read(probe_manifest)).fetch('rows').select { |row| row.fetch('subject').fetch('kind') == 'method' }
summary['provider_probe'] = { 'fixture' => 'spec/fixtures/porting_inventory/coverage.rb',
                              'ruby_lexical_method_definitions' => lexical_definitions,
                              'native_method_rows' => probe_rows.size,
                              'native_ids' => probe_rows.map { |row| row.fetch('id') } }

# Adversarial gate: one omitted real declaration must fail against a fresh store.
omitted = JSON.parse(File.read(seed))
removed_id = omitted.fetch('rows').shift.fetch('id')
omitted_seed = write_json('omitted.json', omitted)
omitted_config = write_json('omitted-config.json', config('omitted-project'))
omitted_request = write_json('omitted-init.json', { 'version' => 1, 'store' => 'project', 'seed' => omitted_seed })
raise 'Omission fixture initialization failed' unless command('omitted-init', 'initialize', '--config', omitted_config, '--request', omitted_request)['exit'].zero?
omission = command('omitted-audit', 'audit', '--config', omitted_config, '--language', 'ruby', '--include-tests')
raise 'Audit accepted an omitted declaration' if omission['exit'].zero?
raise 'Audit failed for an unrelated reason' unless omission['data']['code'] == 'audit_failed' &&
  omission['data'].fetch('details').fetch('missing').include?(removed_id)
summary['adversarial'] = { 'omission_rejected' => true, 'omitted_id' => removed_id }
raise 'Readiness check changed authoritative ledgers' unless LEDGERS.all? do |name, path|
  Digest::SHA256.file(path).hexdigest == LEDGER_HASHES.fetch(name)
end
summary['authoritative_ledgers_unchanged'] = true
summary['blockers'] = []
summary['ready_for_migration_review'] = true
summary['live_ledger_switched'] = false
metadata_path = File.join(review_dir, 'toolchain.json')
if File.file?(metadata_path)
  toolchain = JSON.parse(File.read(metadata_path))
  summary['toolchain'] = toolchain if toolchain['porting_binary_sha256'] == summary['binary_sha256']
end
File.write(File.join(SCRATCH, 'summary.json'), JSON.pretty_generate(summary) + "\n")
puts JSON.pretty_generate(summary)
warn "Candidate artifacts: #{SCRATCH}"
exit 0
