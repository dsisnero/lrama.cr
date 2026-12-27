require 'json'
require 'stringio'
require 'fileutils'
SOURCE_ROOT = File.expand_path(ARGV.fetch(0, 'lrama'))
require File.join(SOURCE_ROOT, 'lib/lrama')

ROOT = 'temp/command-io-contracts'
TEXT = "%token A\n%%\nstart: A;\n"
class CommandInput < StringIO
  attr_reader :events
  def initialize(mode, text = TEXT)
    super(text)
    @mode, @events = mode, []
  end
  def read(*)
    @events << 'read'
    raise 'read failed' if @mode == 'read-failure'
    super
  end
  def close
    @events << 'close'
    raise 'close failed' if @mode == 'close-failure'
    super
  end
end
class IOCommand < Lrama::Command
  attr_reader :events
  def initialize(argv, input)
    @events = []
    super(argv)
    @options.y = input
  end
  def read_probe
    read_input
  end
  [:read_input, :build_grammar, :compute_status, :render_output].each do |name|
    define_method(name) do |*args|
      @events << name.to_s
      super(*args)
    end
  end
  private :read_input, :build_grammar, :compute_status, :render_output
end

def outcome
  old_stderr = $stderr
  $stderr = StringIO.new
  value = yield
  [false, value, nil]
rescue Exception => error
  [true, nil, [error.class.name, error.message.gsub(SOURCE_ROOT, '{source}'), error.is_a?(SystemExit) ? error.status : nil, $stderr.string]]
ensure
  $stderr = old_stderr
end

FileUtils.mkdir_p(ROOT)
shared, boundaries = [], []
%w[success read-failure close-failure closed].each do |mode|
  input = CommandInput.new(mode)
  input.close if mode == 'closed'
  command = IOCommand.new(['-', 'virtual.y'], input)
  failed, value, error = outcome { command.read_probe }
  shared << ['read', mode, failed, value, input.events, input.closed?]
  boundaries << ['read', mode, error] if error
end
%w[open closed].each do |mode|
  path = "#{ROOT}/input.y"
  File.write(path, TEXT)
  input = File.open(path)
  input.close if mode == 'closed'
  command = IOCommand.new(['-', 'virtual.y'], input)
  failed, value, error = outcome { command.read_probe }
  shared << ['file-read', mode, failed, value, input.closed?]
  boundaries << ['file-read', mode, error] if error
end
%w[read-failure close-failure grammar-failure render-failure closed-input].each do |name|
  mode = {'grammar-failure' => 'success', 'render-failure' => 'success', 'closed-input' => 'closed'}.fetch(name, name)
  input = CommandInput.new(mode, name == 'grammar-failure' ? "%%\nstart A;\n" : TEXT)
  input.close if mode == 'closed'
  output = "#{ROOT}/parser.out"
  File.write(output, "existing output\n")
  args = ['-o', output, '-', 'virtual.y']
  args.unshift('-S', 'not-a-template') if name == 'render-failure'
  command = IOCommand.new(args, input)
  failed, _value, error = outcome { command.run }
  shared << ['command', name, failed, command.events, input.events, input.closed?, File.read(output)]
  boundaries << ['command', name, error]
end
lines = (ARGV.include?('--boundaries') ? boundaries : shared).map(&:to_json)
if ARGV.include?('--receipt')
  abort 'Source Command IO contracts changed' unless lines == File.readlines('spec/fixtures/command_io/oracle.jsonl', chomp: true)
  puts JSON.generate(version: 1, tests: [{id: 'command-io-source', collected: lines.size, executed: lines.size, passed: lines.size, skipped: 0}])
else
  puts lines
end
