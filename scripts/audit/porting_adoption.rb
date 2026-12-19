# frozen_string_literal: true
# Exercise evidence policies against the full reviewed candidate, without touching live ledgers.
require 'json'
require 'open3'
require 'fileutils'
require 'tmpdir'
require 'digest'
require 'rbconfig'
require_relative '../porting_workflow'

root = File.expand_path('../..', __dir__)
Dir.chdir(root)
binary = PortingWorkflow.binary(root)
run = Dir.glob('temp/porting-readiness/*/merged.json').max_by { |path| File.mtime(path) }
abort 'Run make porting-readiness first' unless run
scratch = File.join(root, 'temp/porting-adoption', "#{Time.now.utc.strftime('%Y%m%dT%H%M%S')}-#{Process.pid}")
FileUtils.mkdir_p(scratch)
write = lambda do |name, value|
  path = File.join(scratch, name)
  File.write(path, JSON.pretty_generate(value) + "\n")
  path
end
call = lambda do |name, operation, config, request = nil, extra = []|
  args = [binary, operation, '--config', config]
  args += ['--request', write.call("#{name}-request.json", request.merge('version' => 1))] if request
  stdout, stderr, status = Open3.capture3(*args, *extra)
  File.write(File.join(scratch, "#{name}.stdout.json"), stdout)
  File.write(File.join(scratch, "#{name}.stderr.json"), stderr)
  data = JSON.parse(status.success? ? stdout : stderr)
  [status.exitstatus, data.fetch(status.success? ? 'result' : 'error')]
end
success = lambda do |result|
  raise JSON.pretty_generate(result) unless result.first.zero?
  result.last
end
seed = JSON.parse(File.read(run))
row = seed.fetch('rows').find { |item| item.fetch('id').include?('counter.rb::method::') && item.fetch('subject').fetch('name') == 'Lrama::Grammar::Counter#increment' }
raise 'Real Counter increment declaration absent' unless row
identity = row.fetch('id')
stage = Dir.mktmpdir('lrama-porting-', '/private/tmp')
configuration = PortingWorkflow.configuration(root, scratch, stage)
checks = configuration.fetch('workflow').fetch('verification').fetch('profile').fetch('checks')
config = write.call('porting.json', configuration)
seed_path = write.call('seed.json', seed)
revision = success.call(call.call('initialize', 'initialize', config, { 'store' => 'project', 'seed' => seed_path, 'completion' => true })).fetch('revision')
update = success.call(call.call('record-test-reference', 'update', config, { 'id' => identity, 'expected_revision' => revision,
  'operation_id' => 'counter-test-reference', 'dry_run' => false,
  'patch' => { 'references' => row.fetch('references') + [{ 'role' => 'test', 'locator' => 'scripts/audit/counter_receipt.cr', 'scheme' => 'path' }] } }))
revision = update.fetch('after_revision')
success.call(call.call('initialize-receipts', 'initialize', config, { 'store' => 'receipts' }))
verified = success.call(call.call('verify', 'verify', config, { 'id' => identity, 'expected_revision' => revision, 'check_ids' => checks.map { |check| check.fetch('id') } }))
raise 'Real execution ineligible' unless verified.fetch('eligible')
evidence = verified.fetch('evidence_sha256')
request = { 'id' => identity, 'expected_revision' => revision, 'operation_id' => 'counter-proof-v1', 'evidence' => evidence }
success.call(call.call('complete-preview', 'complete', config, request.merge('dry_run' => true)))
completed = success.call(call.call('complete', 'complete', config, request.merge('dry_run' => false)))
checked = success.call(call.call('check', 'check', config, { 'id' => identity }))
raise 'Completed receipt not eligible' unless checked.fetch('eligible')
export = File.join(scratch, 'export.json')
success.call(call.call('export', 'export', config, nil, ['--out', export]))
audit = success.call(call.call('completed-audit', 'audit', config, nil, ['--language', 'ruby', '--include-tests']))
raise 'Completed store audit failed' unless audit.fetch('ok')
# A real local clone, including an independent checkout of the pinned submodule.
clone = File.join(scratch, 'fresh-clone')
[[root, clone], [File.join(root, 'lrama'), File.join(clone, 'lrama')]].each do |source, destination|
  stdout, stderr, status = Open3.capture3('git', '-c', 'core.hooksPath=/dev/null', 'clone', '--quiet', '--no-hardlinks', source, destination)
  raise "Fresh clone failed: #{stdout}#{stderr}" unless status.success?
end
# Until this feature is committed, overlay only its explicitly declared new inputs.
%w[porting.json plans/porting-workflow.json scripts/porting.rb scripts/porting_workflow.rb scripts/audit/counter_receipt.rb scripts/audit/counter_receipt.cr].each do |path|
  FileUtils.mkdir_p(File.dirname(File.join(clone, path)))
  FileUtils.cp(File.join(root, path), File.join(clone, path))
end
clone_configuration = PortingWorkflow.configuration(clone, File.join(scratch, 'clone-store'), stage)
clone_config = write.call('clone-config.json', clone_configuration)
clone_revision = success.call(call.call('clone-initialize', 'initialize', clone_config,
  { 'store' => 'project', 'seed' => export, 'completion' => true })).fetch('revision')
success.call(call.call('clone-initialize-receipts', 'initialize', clone_config, { 'store' => 'receipts' }))
clone_export = File.join(scratch, 'clone-export.json')
success.call(call.call('clone-export', 'export', clone_config, nil, ['--out', clone_export]))
raise 'Fresh initialization changed seed' unless JSON.parse(File.read(clone_export)) == JSON.parse(File.read(export))
success.call(call.call('clone-audit', 'audit', clone_config, nil, ['--language', 'ruby', '--include-tests']))
# Historical receipt provenance cannot certify a different project identity.
old_check = success.call(call.call('clone-old-evidence', 'check', clone_config, { 'id' => identity, 'evidence' => evidence }))
raise 'Fresh project accepted absent historical receipt' if old_check.fetch('eligible')
fresh = success.call(call.call('clone-verify', 'verify', clone_config,
  { 'id' => identity, 'expected_revision' => clone_revision, 'check_ids' => checks.map { |check| check.fetch('id') } }))
raise 'Fresh clone verification ineligible' unless fresh.fetch('eligible')
fresh_request = { 'id' => identity, 'expected_revision' => clone_revision, 'operation_id' => 'clone-completion',
                  'evidence' => fresh.fetch('evidence_sha256'), 'dry_run' => false }
# Only cloned files are mutated. Each rejection must identify the expected cause.
%w[source target].each do |side|
  path = side == 'source' ? File.join(clone, 'lrama/lib/lrama/grammar/counter.rb') : File.join(clone, 'src/lrama/grammar/counter.cr')
  original = File.read(path)
  begin
    File.write(path, original + "\n# changed after verification\n")
    stale = success.call(call.call("#{side}-stale-check", 'check', clone_config, { 'id' => identity, 'evidence' => fresh.fetch('evidence_sha256') }))
    raise 'Changed input remained eligible' if stale.fetch('eligible')
    raise 'Wrong stale reason' unless stale.fetch('assessment').fetch('findings').any? { |finding| finding['freshness'] && finding['freshness']['reason'] == 'inputs_changed' }
    rejected = call.call("#{side}-stale-complete", 'complete', clone_config, fresh_request)
    raise 'Stale completion accepted' unless rejected.first == 1 && rejected.last.fetch('code') == 'completion_rejected'
  ensure
    File.write(path, original)
  end
end
# Execution failure consumes real native/source behavior rather than fabricated counts.
%w[source target].each do |side|
  path = side == 'source' ? File.join(clone, 'lrama/lib/lrama/grammar/counter.rb') : File.join(clone, 'src/lrama/grammar/counter.cr')
  original = File.read(path)
  begin
    changed = original.sub(side == 'source' ? '@number += 1' : 'value + 1', side == 'source' ? '@number += 2' : 'value + 2')
    raise 'Behavior mutation did not apply' if changed == original
    File.write(path, changed)
    failed = call.call("#{side}-execution-failure", 'verify', clone_config,
      { 'id' => identity, 'expected_revision' => clone_revision, 'check_ids' => checks.map { |check| check.fetch('id') } })
    raise 'Corrupt behavior passed verification' unless failed.first == 1 && failed.last.fetch('code') == 'verification_failed'
  ensure
    File.write(path, original)
  end
end
success.call(call.call('clone-complete', 'complete', clone_config, fresh_request))
# The application audit must reject real omissions and nonexistent references.
%w[omission reference].each do |case_name|
  broken = JSON.parse(File.read(export))
  broken_id = if case_name == 'omission'
                broken.fetch('rows').shift.fetch('id')
              else
                entry = broken.fetch('rows').find { |item| item.fetch('id') == identity }
                entry.fetch('references') << { 'role' => 'implementation', 'scheme' => 'path', 'locator' => 'src/absent_porting_probe.cr' }
                identity
              end
  broken_config = JSON.parse(JSON.generate(clone_configuration))
  broken_config.fetch('inventory')['path'] = File.join(scratch, "#{case_name}-project")
  broken_path = write.call("#{case_name}-config.json", broken_config)
  broken_seed = write.call("#{case_name}-seed.json", broken)
  success.call(call.call("#{case_name}-initialize", 'initialize', broken_path, { 'store' => 'project', 'seed' => broken_seed }))
  rejected = call.call("#{case_name}-audit", 'audit', broken_path, nil, ['--language', 'ruby', '--include-tests'])
  raise "#{case_name} audit did not reject" unless rejected.first == 1 && rejected.last.fetch('code') == 'audit_failed'
  details = rejected.last.fetch('details')
  raise 'Omission rejection did not name the entity' if case_name == 'omission' && !details.fetch('missing').include?(broken_id)
  raise 'Reference rejection did not name the path' if case_name == 'reference' && !details.fetch('errors').any? { |error| error.include?('src/absent_porting_probe.cr') }
end
probe = File.join(clone, 'lrama/lib/lrama/adoption_drift_probe.rb')
File.write(probe, "module Lrama; class AdoptionDriftProbe; end; end\n")
rejected = call.call('source-drift-audit', 'audit', clone_config, nil, ['--language', 'ruby', '--include-tests'])
raise 'Source drift was not detected' unless rejected.first == 1 && rejected.last.fetch('code') == 'audit_failed' &&
  rejected.last.fetch('details').fetch('missing').any? { |id| id.include?('AdoptionDriftProbe') }
FileUtils.rm(probe)
# Exercise the same gate used by a new checkout, including body-only source drift.
FileUtils.cp(export, File.join(clone, 'plans/inventory/ruby_baseline.json'))
stdout, stderr, status = Open3.capture3(RbConfig.ruby, File.join(clone, 'scripts/porting.rb'), 'inventory')
File.write(File.join(scratch, 'clone-gate.stdout.txt'), stdout)
File.write(File.join(scratch, 'clone-gate.stderr.txt'), stderr)
raise "Fresh clone live gate failed: #{stderr}" unless status.success?
path = File.join(clone, 'lrama/lib/lrama/grammar/counter.rb')
original = File.read(path)
begin
  File.write(path, original + "\n# body-only source drift\n")
  stdout, stderr, status = Open3.capture3(RbConfig.ruby, File.join(clone, 'scripts/porting.rb'), 'inventory')
  File.write(File.join(scratch, 'body-drift-gate.stdout.txt'), stdout)
  File.write(File.join(scratch, 'body-drift-gate.stderr.txt'), stderr)
  raise 'Source digest drift accepted' if status.success?
  raise 'Wrong source digest rejection' unless stderr.include?('Source baseline drift')
ensure
  File.write(path, original)
end
# Existing local decisions must survive a failed gate rather than being reseeded.
local_config = File.join(clone, 'temp/porting/config.json')
local_revision = success.call(call.call('local-inventory', 'inventory', local_config)).fetch('revision')
success.call(call.call('local-edit', 'update', local_config, { 'id' => identity, 'expected_revision' => local_revision,
  'operation_id' => 'local-edit', 'dry_run' => false, 'patch' => { 'notes' => 'unexported review edit' } }))
stdout, stderr, status = Open3.capture3(RbConfig.ruby, File.join(clone, 'scripts/porting.rb'), 'inventory')
File.write(File.join(scratch, 'unexported-gate.stdout.txt'), stdout)
File.write(File.join(scratch, 'unexported-gate.stderr.txt'), stderr)
raise 'Unexported edit accepted or wrong rejection' if status.success? || !stderr.include?('Store differs from committed export')
local_export = File.join(scratch, 'local-edit-export.json')
success.call(call.call('local-edit-export', 'export', local_config, nil, ['--out', local_export]))
raise 'Gate reset an existing decision' unless JSON.parse(File.read(local_export)).fetch('rows').find { |item| item.fetch('id') == identity }.fetch('decision').fetch('notes') == 'unexported review edit'
summary = { 'version' => 1, 'id' => identity, 'evidence_sha256' => evidence, 'verified' => true,
            'completion_applied' => true, 'historical_claims_not_recertified' => seed.fetch('rows').count { |item| item.fetch('decision').fetch('recorded_status') == 'ported' } - 1,
            'fresh_clone_live_gate_passed' => true, 'body_only_source_drift_rejected' => true, 'fresh_clone_seed_equal' => true, 'fresh_clone_reverified' => true,
            'absent_receipt_rejected' => true, 'source_and_target_staleness_rejected' => true,
            'source_and_target_behavior_corruption_rejected' => true,
            'unexported_store_edit_rejected_and_preserved' => true, 'omission_rejected' => true, 'reference_rejected' => true, 'source_drift_rejected' => true,
            'live_ledger_switched' => false }
write.call('summary.json', summary)
puts JSON.pretty_generate(summary)
warn "Adoption artifacts: #{scratch}"
FileUtils.remove_entry(stage)
