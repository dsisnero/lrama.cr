# frozen_string_literal: true
# Check reviewed identity data against immutable source and a real CLI snapshot.
require 'json'
require 'digest'
require 'ripper'

root = File.expand_path('../..', __dir__)
artifacts = File.expand_path(ARGV.fetch(0) { abort 'Usage: ruby scripts/audit/verify_import_maps.rb ARTIFACTS [REVIEW_DIR]' })
review_dir = ARGV[1] ? File.expand_path(ARGV[1]) : File.join(root, 'plans/inventory/porting-migration')
load_json = ->(path) { JSON.parse(File.read(path)) }
evidence = load_json.call(File.join(review_dir, 'review-evidence.json'))
baseline = load_json.call(File.join(artifacts, 'full.json'))
native = load_json.call(File.join(artifacts, 'discover.stdout.json')).fetch('result')
raise 'Source revision changed' unless baseline.fetch('baseline').fetch('source_revision') == evidence.fetch('source_revision')
raise 'Discovered ID set changed' unless baseline.fetch('baseline').fetch('source_manifest_sha256') == evidence.fetch('source_manifest_sha256')
evidence.fetch('source_files').each do |file, hash|
  raise "Source file changed: #{file}" unless Digest::SHA256.file(File.join(root, 'lrama', file)).hexdigest == hash
end
ledgers = { 'declarations' => 'ruby_port_inventory.tsv', 'tests' => 'ruby_test_parity.tsv' }
ledgers.each do |name, file|
  path = File.join(root, 'plans/inventory', file)
  raise "Legacy input changed: #{file}" unless Digest::SHA256.file(path).hexdigest == evidence.fetch('ledger_sha256').fetch(name)
end
kind_map = { 'class' => 'type', 'module' => 'namespace', 'const' => 'constant', 'func' => 'method', 'method' => 'method', 'test' => 'test' }
raw = {}
native.fetch('items').each do |item|
  next unless kind_map.key?(item['kind'])
  file, kind, name = item.fetch('id').split('::', 3)
  raw["#{file}::#{kind_map.fetch(kind)}::#{name}"] = item
end
baseline_ids = baseline.fetch('rows').map { |row| row.fetch('id') }
providers = native.fetch('test_reports').to_h { |report| [report.fetch('file_path'), report.fetch('providers')] }
lexical_cache = {}
lexical_methods = lambda do |file|
  lexical_cache[file] ||= begin
    tree = Ripper.sexp(File.read(File.join(root, 'lrama', file)))
    raise "Ruby parsing failed: #{file}" unless tree
    methods = []
    walk = lambda do |node|
      next unless node.is_a?(Array)
      token = case node[0]
              when :def then node[1]
              when :defs then node[3]
              end
      methods << [token[1], token[2][0]] if token
      node.each { |child| walk.call(child) if child.is_a?(Array) }
    end
    walk.call(tree)
    methods
  end
end

counts = {}
ledgers.each do |group, file|
  legacy_ids = File.readlines(File.join(root, 'plans/inventory', file)).reject { |line| line.start_with?('#') }
                   .map { |line| line.split("\t", 2).first.strip }
  mappings = load_json.call(File.join(review_dir, "#{group}-import-map.json")).fetch('mappings')
  reviews = evidence.fetch(group).to_h { |entry| [entry.fetch('legacy_id'), entry] }
  raise "Evidence set differs: #{group}" unless reviews.keys.sort == mappings.keys.sort
  raise "Destination collision: #{group}" unless mappings.values.uniq.size == mappings.size
  mappings.each do |old, target|
    raise "Unknown original row: #{old}" unless legacy_ids.include?(old)
    raise "Unknown native row: #{target}" unless baseline_ids.include?(target)
    source_file, source_kind, source_name = old.split('::', 3)
    target_file, target_kind, target_name = target.split('::', 3)
    raise "Mapping crosses source files: #{old}" unless source_file == target_file
    review = reviews.fetch(old)
    helper_bridge = review['rule'] == 'legacy_test_helper_to_method' && source_kind == 'test' && target_kind == 'method'
    raise "Unreviewed kind change: #{old}" unless kind_map.fetch(source_kind) == target_kind || helper_bridge
    if helper_bridge
      raise "Missing helper rationale: #{old}" if review.fetch('rationale').strip.empty?
      leaf = target_name.split('.').last
      raise "Helper name changed: #{old}" unless source_name == leaf && source_name.start_with?('test_')
      item = raw.fetch(target)
      raise "Helper line changed: #{old}" unless item.fetch('span').fetch('start_line') == review.fetch('source_line')
      definitions = lexical_methods.call(source_file).select { |name, _line| name == leaf }
      raise "Ambiguous helper method: #{old}" unless definitions == [[leaf, review.fetch('source_line')]]
      next
    end
    if group == 'tests'
      candidates = providers.fetch(source_file).flat_map { |provider| provider.fetch('candidates') }
      matching = candidates.select do |candidate|
        meta = candidate.fetch('metadata')
        meta.fetch('legacy_name', meta.fetch('description', '')).strip == source_name.strip
      end
      raise "Ambiguous lexical example: #{old}" unless matching.size == 1
      candidate = matching.first
      raise "Wrong lexical test identity: #{old}" unless candidate.fetch('name') == target_name
      raise "Example occurrence moved: #{old}" unless candidate.fetch('span').fetch('start_byte') == review.fetch('source_byte')
      raise "Example line moved: #{old}" unless candidate.fetch('span').fetch('start_line') == review.fetch('source_line')
      next
    end
    item = raw.fetch(target)
    span = item.fetch('span')
    raise "Declaration line moved: #{old}" unless span.fetch('start_line') == review.fetch('source_line')
    leaf = target_name.split('::').last.split('.').last
    source = File.binread(File.join(root, 'lrama', source_file))
    token = source.byteslice(span.fetch('start_byte')...span.fetch('end_byte')).force_encoding('UTF-8')
    raise "Wrong native source token: #{old}" unless token == leaf
    case review.fetch('rule')
    when 'same_file_kind_and_unique_leaf'
      candidates = baseline_ids.select do |id|
        f, k, name = id.split('::', 3)
        f == source_file && k == target_kind && name.split('::').last.split('.').last == leaf
      end
      raise "Ambiguous native declaration: #{old}" unless candidates == [target]
      if target_kind == 'method'
        definitions = lexical_methods.call(source_file).select { |name, _line| name == leaf }
        raise "Ambiguous Ruby method: #{old}" unless definitions == [[leaf, review.fetch('source_line')]]
      end
    when 'reviewed_enclosing_class'
      raise "Missing manual rationale: #{old}" if review.fetch('rationale').strip.empty?
      raise "No matching Ruby definition: #{old}" unless lexical_methods.call(source_file).include?([leaf, review.fetch('source_line')])
    else
      raise "Unknown review rule: #{old}"
    end
  end
  counts[group] = mappings.size
end
# Every original missing-only test decision must survive in the reviewed full copy.
provenance = load_json.call(File.join(review_dir, 'test-copy-provenance.json'))
raise 'Test-copy source revision changed' unless provenance.fetch('source_revision') == evidence.fetch('source_revision')
raise 'Test-copy discovery scope changed' unless provenance.fetch('source_manifest_sha256') == evidence.fetch('source_manifest_sha256')
provenance.fetch('source_files').each do |file, hash|
  raise "Test source changed: #{file}" unless Digest::SHA256.file(File.join(root, 'lrama', file)).hexdigest == hash
end
original_path = File.join(root, 'plans/inventory', ledgers.fetch('tests'))
raise 'Test-copy original hash changed' unless Digest::SHA256.file(original_path).hexdigest == provenance.fetch('original_ledger_sha256')
original_rows = File.readlines(original_path).reject { |line| line.start_with?('#') }.map { |line| line.chomp.split("\t", -1) }
decisions = provenance.fetch('decisions')
raise 'Test-copy original decisions differ' unless decisions.map { |entry| entry.fetch('source_values') }.sort == original_rows.sort
copy_path = File.join(review_dir, 'reviewed-tests.tsv')
raise 'Reviewed test copy changed' unless Digest::SHA256.file(copy_path).hexdigest == provenance.fetch('reviewed_ledger_sha256')
copy_rows = File.readlines(copy_path).reject { |line| line.start_with?('#') }.map { |line| line.chomp.split("\t", -1) }
copy_by_id = copy_rows.to_h { |row| [row.first, row] }
raise 'Duplicate reviewed test identity' unless copy_by_id.size == copy_rows.size
expected_ids = []
decisions.each do |entry|
  old, status, refs, notes = entry.fetch('source_values')
  raise "Only unaudited decisions may expand: #{old}" unless status == 'missing' && refs == '-'
  file, _kind, name = old.strip.split('::', 3)
  if name == 'test_parser' && file == 'spec/lrama/integration_spec.rb'
    expected = ["#{file}::method::IntegrationHelper.test_parser"]
  else
    candidates = providers.fetch(file).flat_map { |provider| provider.fetch('candidates') }
    expected = candidates.select do |candidate|
      meta = candidate.fetch('metadata')
      meta.fetch('legacy_name', meta.fetch('description', '')).strip == name.strip
    end.map { |candidate| "#{file}::test::#{candidate.fetch('name')}" }
  end
  raise "Occurrence expansion differs: #{old}" unless expected.any? && expected.sort == entry.fetch('targets').map { |target| target.fetch('id') }.sort
  expected.each do |id|
    raise "Invented source occurrence: #{id}" unless baseline_ids.include?(id)
    copy = copy_by_id.fetch(id)
    expected_note = "Legacy test decision: #{old.strip}; original notes: #{notes}; lexical source occurrence, runtime coverage unclaimed."
    raise "Original decision lost: #{old}" unless copy == [id, id.split('::', 3)[1], status, refs, expected_note]
  end
  expected_ids.concat(expected)
end
normalization_map_path = File.join(review_dir, 'reviewed-tests-import-map.json')
normalization_map = load_json.call(normalization_map_path).fetch('mappings')
expected_normalization = expected_ids.reject { |id| id.strip == id }.to_h { |id| [id.strip, id] }
raise 'Canonical whitespace mappings changed' unless normalization_map == expected_normalization &&
  Digest::SHA256.file(normalization_map_path).hexdigest == provenance.fetch('reviewed_import_map_sha256')
raise 'Test-copy target rows differ' unless expected_ids.uniq.size == expected_ids.size && expected_ids.sort == copy_by_id.keys.sort
raise 'Test-copy counts differ' unless original_rows.size == provenance.fetch('original_rows') && copy_rows.size == provenance.fetch('reviewed_rows')
puts JSON.generate({ verified: true, mappings: counts, source_revision: evidence.fetch('source_revision'),
                     reviewed_tests: { original_rows: original_rows.size, occurrence_rows: copy_rows.size, decisions_preserved: true } })
