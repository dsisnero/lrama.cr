# frozen_string_literal: true
# Identity/provenance checks only; discovery and import remain in the canonical tools.
require 'json'
require 'digest'
require 'ripper'

root = File.expand_path('../..', __dir__)
artifacts = File.expand_path(ARGV.fetch(0) { abort 'Usage: ruby scripts/audit/verify_import_maps.rb ARTIFACTS [REVIEW_DIR]' })
review_dir = ARGV[1] ? File.expand_path(ARGV[1]) : File.join(root, 'plans/inventory/porting-migration')
load_json = ->(path) { JSON.parse(File.read(path)) }
proof = load_json.call(File.join(review_dir, 'decision-provenance.json'))
raise 'Unsupported review schema' unless proof.fetch('version') == 2
baseline = load_json.call(File.join(artifacts, 'full.json'))
native = load_json.call(File.join(artifacts, 'discover.stdout.json')).fetch('result')
raise 'Source revision changed' unless baseline.fetch('baseline').fetch('source_revision') == proof.fetch('source_revision')
raise 'Discovered ID set changed' unless baseline.fetch('baseline').fetch('source_manifest_sha256') == proof.fetch('source_manifest_sha256')
raise 'Source scope narrowed' unless baseline.fetch('scope') == { 'include_paths' => ['.'], 'exclude_patterns' => [] }
proof.fetch('source_files').each do |file, hash|
  raise "Source changed: #{file}" unless Digest::SHA256.file(File.join(root, 'lrama', file)).hexdigest == hash
end
proof.fetch('reviewed_files_sha256').each do |file, hash|
  raise "Review input changed: #{file}" unless File.basename(file) == file && Digest::SHA256.file(File.join(review_dir, file)).hexdigest == hash
end
ledgers = { 'declarations' => 'ruby_port_inventory.tsv', 'tests' => 'ruby_test_parity.tsv' }
originals = {}
ledgers.each do |name, file|
  path = File.join(root, 'plans/inventory', file)
  raise "Original ledger changed: #{file}" unless Digest::SHA256.file(path).hexdigest == proof.fetch('original_ledger_sha256').fetch(name)
  originals[name] = File.readlines(path).reject { |line| line.start_with?('#') }.map { |line| line.chomp.split("\t", -1) }
  raise "Original decisions differ: #{name}" unless proof.fetch(name).map { |entry| entry.fetch('source_values') }.sort == originals[name].sort
end

# Replay the installed regex extractor to recover every original source occurrence.
# The parser implementation is required from its installed location, never copied.
skill_dir = ENV.fetch('PARITY_SKILL_DIR', File.expand_path('~/.codex/skills/cross-language-crystal-parity'))
legacy = File.join(skill_dir, 'scripts/parity_inventory_lib.rb')
raise 'Legacy extractor changed' unless Digest::SHA256.file(legacy).hexdigest == proof.fetch('legacy_extractor').fetch('sha256')
require legacy
class IdentityReviewSource
  def initialize(text)
    @text = text
  end

  def each_line
    @text.each_line.with_index(1) do |line, number|
      Thread.current[:identity_review_line] = number
      yield line
    end
  end
end
origins = Hash.new { |hash, key| hash[key] = [] }
hook = Module.new do
  define_method(:emit_source) do |file, kind, name|
    item = super(file, kind, name)
    origins[item.id] << { 'id' => item.id, 'line' => Thread.current[:identity_review_line], 'kind' => kind, 'name' => name }
    item
  end
end
ParityInventory.singleton_class.prepend(hook)
originals.fetch('declarations').map { |row| row.first.split('::', 2).first }.uniq.each do |file|
  ParityInventory.extract_ruby(file, IdentityReviewSource.new(File.read(File.join(root, 'lrama', file))))
end
raise 'Legacy declaration scope changed' unless origins.keys.sort == originals.fetch('declarations').map(&:first).sort
kind_map = { 'class' => 'type', 'module' => 'namespace', 'const' => 'constant', 'func' => 'method', 'method' => 'method' }
leaf = ->(name) { name.sub(/ \[ruby:\d+\]#*$/, '').split(/::|#|\./).last }
baseline_ids = baseline.fetch('rows').map { |row| row.fetch('id') }
source_items = Hash.new { |hash, key| hash[key] = [] }
native.fetch('items').each do |item|
  next unless item['scope'] == 'source' && kind_map.key?(item['kind']) && item['span']
  file, kind, name = item.fetch('id').split('::', 3)
  id = "#{file}::#{kind_map.fetch(kind)}::#{name}"
  next unless baseline_ids.include?(id)
  source_items[[file, item.fetch('span').fetch('start_line'), kind_map.fetch(kind), leaf.call(name)]] << id
end
providers = native.fetch('test_reports').to_h { |report| [report.fetch('file_path'), report.fetch('providers')] }
expected = { 'declarations' => [], 'tests' => [] }
scalar_maps = { 'declarations' => {}, 'tests' => {} }
proof.fetch('declarations').each do |entry|
  old, kind, status, refs, notes = entry.fetch('source_values')
  raise "Original source origins differ: #{old}" unless entry.fetch('origins') == origins.fetch(old)
  file, _kind, name = old.split('::', 3)
  ids = origins.fetch(old).map do |origin|
    matches = source_items.fetch([file, origin.fetch('line'), kind_map.fetch(kind), leaf.call(name)])
    raise "Ambiguous declaration origin: #{old}" unless matches.size == 1
    matches.first
  end
  raise "Declaration targets differ: #{old}" unless ids.sort == entry.fetch('targets').map { |target| target.fetch('id') }.sort
  raise "Evidence cannot expand: #{old}" if ids.size > 1 && (status != 'missing' || refs != '-')
  docs = status == 'intentional_divergence' ? notes.scan(%r{(?:plans|docs)/[\w./-]+\.md}) : []
  raise "Divergence rationale lost: #{old}" if status == 'intentional_divergence' && docs.empty?
  raise "Documentation references differ: #{old}" unless docs == entry.fetch('documentation_refs')
  docs.each { |path| raise "Missing rationale: #{path}" unless File.file?(File.join(root, path)) }
  ids.each do |id|
    expected['declarations'] << [id, id.split('::', 3)[1], status, refs, docs.empty? ? '-' : docs.join(','),
                                "Legacy declaration decision: #{old}; original notes: #{notes}"]
  end
  scalar_maps['declarations'][old] = ids.first if ids.size == 1
end
proof.fetch('tests').each do |entry|
  old, status, refs, notes = entry.fetch('source_values')
  raise "Only missing test decisions can expand: #{old}" unless status == 'missing' && refs == '-'
  file, _kind, name = old.strip.split('::', 3)
  if name == 'test_parser' && file == 'spec/lrama/integration_spec.rb'
    matches = source_items.fetch([file, 28, 'method', 'test_parser'])
    raise 'Legacy helper method is ambiguous' unless matches.size == 1
    ids = matches
  else
    ids = providers.fetch(file).flat_map { |provider| provider.fetch('candidates') }.select do |candidate|
      meta = candidate.fetch('metadata')
      meta.fetch('legacy_name', meta.fetch('description', '')).strip == name.strip
    end.map { |candidate| "#{file}::test::#{candidate.fetch('name')}" }
  end
  raise "Test occurrence coverage differs: #{old}" unless ids.any? && ids.sort == entry.fetch('targets').map { |target| target.fetch('id') }.sort
  ids.each do |id|
    raise "Invented test identity: #{id}" unless baseline_ids.include?(id)
    expected['tests'] << [id, id.split('::', 3)[1], status, refs, '-',
                         "Legacy test decision: #{old.strip}; original notes: #{notes}; lexical source occurrence, runtime coverage unclaimed."]
  end
  scalar_maps['tests'][old.strip] = ids.first if ids.size == 1
end
expected.each do |group, rows|
  raise "Destination collision: #{group}" unless rows.map(&:first).uniq.size == rows.size
  actual = File.readlines(File.join(review_dir, "reviewed-#{group}.tsv")).reject { |line| line.start_with?('#') }.map { |line| line.chomp.split("\t", -1) }
  raise "Reviewed decisions differ: #{group}" unless actual.sort == rows.sort
  maps = load_json.call(File.join(review_dir, "#{group}-import-map.json")).fetch('mappings')
  raise "Scalar identity mappings differ: #{group}" unless maps == scalar_maps.fetch(group)
end
combined = File.readlines(File.join(review_dir, 'reviewed-combined.tsv')).reject { |line| line.start_with?('#') }.map { |line| line.chomp.split("\t", -1) }
all_rows = expected.values.flatten(1)
raise 'Combined source decisions differ' unless combined.sort == all_rows.sort && all_rows.map(&:first).uniq.size == all_rows.size
normalizations = all_rows.reject { |row| row.first.strip == row.first }.to_h { |row| [row.first.strip, row.first] }
raise 'Canonical whitespace mappings differ' unless load_json.call(File.join(review_dir, 'reviewed-tests-import-map.json')).fetch('mappings') == normalizations
puts JSON.generate({ verified: true, source_revision: proof.fetch('source_revision'), original_rows: originals.transform_values(&:size),
                     reviewed_rows: expected.transform_values(&:size).merge('combined' => combined.size),
                     mappings: scalar_maps.transform_values(&:size), decisions_preserved: true })
