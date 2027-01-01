# frozen_string_literal: true
require_relative '../porting_workflow'

# Exercise the default profile independently of the caller's scoped profile.
ENV.delete('PORTING_WORKFLOW')
root = File.expand_path('../..', __dir__)
FileUtils.mkdir_p(File.join(root, 'temp'))
checks = 0
Dir.mktmpdir('porting-paths-', File.join(root, 'temp')) do |fixture|
  FileUtils.mkdir_p(File.join(fixture, 'plans'))
  File.write(File.join(fixture, 'plans/porting-workflow.json'), JSON.generate(
    'verification' => {'profile' => {'checks' => []}}
  ))
  [
    ['plans/project', nil, File.join(fixture, 'plans/project')],
    ['plans/branch with spaces/project', nil, File.join(fixture, 'plans/branch with spaces/project')],
    [File.join(fixture, 'absolute/project'), nil, File.join(fixture, 'absolute/project')],
    ['plans/project', File.join(fixture, 'isolated'), File.join(fixture, 'isolated/project')]
  ].each do |configured, override, expected|
    File.write(File.join(fixture, 'porting.json'), JSON.generate(
      'version' => 1, 'source_root' => 'vendor', 'target_root' => '.',
      'inventory' => {'format' => 'sqlite', 'path' => configured}
    ))
    result = PortingWorkflow.configuration(fixture, override, File.join(fixture, 'stage'))
    raise "Wrong project path for #{configured}" unless result.fetch('inventory').fetch('path') == expected
    expected_receipts = File.join(File.dirname(expected), 'receipts-local')
    raise "Wrong receipts path for #{configured}" unless result.fetch('workflow').fetch('verification').fetch('receipts') == expected_receipts
    checks += 2
  end
end
puts "#{checks} configured/default/absolute/isolated project and receipt path assertions pass."
