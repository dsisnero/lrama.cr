# frozen_string_literal: true
# Stage the actual reference renderer/parser libraries so receipts capture their bytes.
require 'fileutils'
require 'json'
root = File.expand_path('../..', __dir__)
records = %w[railroad_diagrams rexml].map do |name|
  specification = name == 'railroad_diagrams' ? Gem::Specification.find_by_name(name, '= 1.1.0') : Gem::Specification.find_by_name(name)
  destination = File.join(root, 'temp/linked-diagrams/reference-gems', name)
  FileUtils.rm_rf(destination)
  FileUtils.mkdir_p(destination)
  FileUtils.cp_r(File.join(specification.full_gem_path, 'lib'), destination)
  { name: name, version: specification.version.to_s }
end
puts JSON.generate(records)
