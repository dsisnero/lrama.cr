# frozen_string_literal: true
require_relative '../porting_workflow'

ENV.delete('PORTING_WORKFLOW')
root = File.expand_path('../..', __dir__)
binary = PortingWorkflow.binary(root)
Dir.mktmpdir('porting-isolation-', File.join(root, 'temp')) do |fixture|
  FileUtils.mkdir_p(File.join(fixture, 'scripts'))
  %w[porting.rb porting_workflow.rb].each do |file|
    FileUtils.cp(File.join(root, 'scripts', file), File.join(fixture, 'scripts', file))
  end
  FileUtils.mkdir_p(File.join(fixture, 'plans'))
  %w[inventory parity.md porting-workflow.json].each do |name|
    File.symlink(File.join(root, 'plans', name), File.join(fixture, 'plans', name))
  end
  File.symlink(File.join(root, 'lrama'), File.join(fixture, 'lrama'))
  configuration = JSON.parse(File.read(File.join(root, 'porting.json')))
  configuration['source_root'] = File.join(root, 'lrama')
  configuration['target_root'] = root
  configuration.fetch('inventory')['path'] = 'plans/isolated branch/project'
  File.write(File.join(fixture, 'porting.json'), JSON.generate(configuration))
  %w[project receipts-local].each do |name|
    path = File.join(fixture, 'plans', name)
    FileUtils.mkdir_p(path)
    File.write(File.join(path, 'preserved.txt'), 'preserved')
  end
  command = [RbConfig.ruby, File.join(fixture, 'scripts/porting.rb'), 'inventory']
  stdout, stderr, status = Open3.capture3(*command)
  raise "Configured bootstrap failed: #{stdout}\n#{stderr}" unless status.success?
  config = File.join(fixture, 'temp/porting/config.json')
  effective = JSON.parse(File.read(config))
  project = File.join(fixture, 'plans/isolated branch/project')
  receipts = File.join(fixture, 'plans/isolated branch/receipts-local')
  raise 'Wrong active project' unless effective.fetch('inventory').fetch('path') == project && File.directory?(project)
  raise 'Wrong active receipts' unless effective.fetch('workflow').fetch('verification').fetch('receipts') == receipts && File.directory?(receipts)
  inventory_json, error, status = Open3.capture3(binary, 'inventory', '--config', config)
  raise error unless status.success?
  inventory = JSON.parse(inventory_json).fetch('result')
  document = JSON.parse(inventory.fetch('document_json'))
  row = document.fetch('rows').find { |entry| entry.fetch('decision').fetch('recorded_status') == 'partial' }
  notes = row.fetch('decision').fetch('notes') + ' Isolated inventory rejection control.'
  request = File.join(fixture, 'temp/update.json')
  File.write(request, JSON.generate(version: 1, id: row.fetch('id'), expected_revision: inventory.fetch('revision'),
    operation_id: 'inventory-isolation-rejection', patch: {notes: notes}, dry_run: false))
  _stdout, error, status = Open3.capture3(binary, 'update', '--config', config, '--request', request)
  raise error unless status.success?
  _stdout, error, status = Open3.capture3(*command)
  raise 'Existing mismatch was not rejected' if status.success? || !error.include?('Store differs from committed export')
  after_json, error, status = Open3.capture3(binary, 'inventory', '--config', config)
  raise error unless status.success?
  after = JSON.parse(JSON.parse(after_json).fetch('result').fetch('document_json'))
  changed = after.fetch('rows').find { |entry| entry.fetch('id') == row.fetch('id') }
  raise 'Existing active store was reset' unless changed.fetch('decision').fetch('notes') == notes
  %w[project receipts-local].each do |name|
    raise 'Preserved store changed' unless Dir.children(File.join(fixture, 'plans', name)).reject { |file| file.start_with?('._') } == ['preserved.txt']
    raise 'Preserved bytes changed' unless File.read(File.join(fixture, 'plans', name, 'preserved.txt')) == 'preserved'
  end
  puts "Real SQLite isolation passes: #{document.fetch('rows').size} rows bootstrap in the configured store; adjacent receipts; existing drift rejects without reset; preserved stores untouched."
end
