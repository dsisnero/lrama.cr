require 'json'
require 'open3'
require 'fileutils'
require 'rbconfig'
root = File.expand_path(ARGV.fetch(0))
raise 'Unexpected source pin' unless IO.popen(['git', '-C', root, 'rev-parse', 'HEAD'], &:read).strip == '15a5a018d11f59d04503b7591ce716d35f2bb565'
raise 'Dirty source' unless system('git', '-C', root, 'diff', '--quiet', 'HEAD', '--')
folder = 'temp/vendor-warnings-cli'
FileUtils.mkdir_p(folder)
cases = JSON.parse(File.read('spec/fixtures/vendor/warnings/cases.json', encoding: 'UTF-8')).select { |entry| ['explicit empty control', 'implicit empty control', 'shift conflict', 'counterexamples multiple lookaheads', 'redeclaration warnings=False none=False', 'inline handlers enabled=True', 'inline midrule enabled=True'].include?(entry['name']) }
raise 'Missing CLI cases' unless cases.size == 7
cases.each do |entry|
  [[], ['-W'], ['-Wnone'], ['-Wcex'], ['-Wnone,cex'], ['-Wcex,no-cex'], ['-Wnone', '-Wall']].each do |args|
    ['lalr', 'ielr'].each do |mode|
      input = "#{folder}/input.y"
      output = "#{folder}/parser.out"
      File.write(input, entry.fetch('text'))
      File.write(output, 'existing output')
      stdout, stderr, status = Open3.capture3(RbConfig.ruby, File.join(root, 'exe/lrama'), "--define=lr.type=#{mode}", *args, '-o', output, input)
      raise "Source CLI failed: #{entry['name']}: #{stderr}" unless status.success?
      puts [entry['name'], args, mode, status.exitstatus, stdout, stderr, File.read(output) != 'existing output'].to_json
    end
  end
end
