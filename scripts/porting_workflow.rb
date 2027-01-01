# frozen_string_literal: true
require 'json'
require 'open3'
require 'fileutils'
require 'digest'
require 'rbconfig'
require 'tmpdir'

# Host adaptation only; discovery, ledger validation and evidence policy stay in Porting.
module PortingWorkflow
  def self.executable(name)
    path = name.include?(File::SEPARATOR) ? name : ENV.fetch('PATH', '').split(File::PATH_SEPARATOR)
      .map { |directory| File.join(directory, name) }.find { |candidate| File.file?(candidate) && File.executable?(candidate) }
    raise "Executable unavailable: #{name}" unless path && File.executable?(path)
    File.realpath(path)
  end

  def self.binary(root)
    path = executable(ENV.fetch('PORTING_BIN', 'porting'))
    expected = JSON.parse(File.read(File.join(root, 'plans/inventory/porting-migration/toolchain.json'))).fetch('porting_binary_sha256')
    raise 'Untested Porting binary: review discovery identities before changing toolchain.json' unless Digest::SHA256.file(path).hexdigest == expected
    path
  end

  def self.configuration(root, directory, stage)
    configuration = JSON.parse(File.read(File.join(root, 'porting.json')))
    %w[source_root target_root].each { |key| configuration[key] = File.expand_path(configuration.fetch(key), root) }
    project = directory ? File.join(directory, 'project') : File.expand_path(configuration.fetch('inventory').fetch('path'), root)
    configuration.fetch('inventory')['path'] = project
    workflow = JSON.parse(File.read(File.expand_path(ENV.fetch('PORTING_WORKFLOW', 'plans/porting-workflow.json'), root)))
    verification = workflow.fetch('verification')
    verification['receipts'] = File.join(File.dirname(project), 'receipts-local')
    verification['work_directory'] = stage
    verification.fetch('profile').fetch('checks').each do |check|
      tool = check.fetch('tool')
      path = case tool.fetch('executable')
             when '@ruby' then RbConfig.ruby
             when '@crystal' then executable('crystal')
             else raise 'Unsupported workflow tool marker'
             end
      version, status = Open3.capture2(path, '--version')
      raise "Unable to identify #{path}" unless status.success?
      tool.merge!('executable' => File.realpath(path), 'version' => version)
      check.fetch('environment')['CRYSTAL_CACHE_DIR'] = File.join(stage, 'cache')
      if check.fetch('environment')['TMPDIR'] == '@cache'
        check.fetch('environment')['TMPDIR'] = File.join(stage, 'cache')
      end
    end
    workflow.delete('planning') if workflow['planning'] == {}
    configuration['workflow'] = workflow
    configuration
  end
end
