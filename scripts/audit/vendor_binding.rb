require 'json'
root = File.expand_path(ARGV.fetch(0))
if File.exist?(File.join(root, '.git')) || !ARGV.include?('--receipt')
  raise 'Unexpected source pin' unless IO.popen(['git', '-C', root, 'rev-parse', 'HEAD'], &:read).strip == '15a5a018d11f59d04503b7591ce716d35f2bb565'
  raise 'Dirty source' unless system('git', '-C', root, 'diff', '--quiet', 'HEAD', '--')
end
require File.join(root, 'lib/lrama')

module BindingObservations
  RHS = Lrama::Grammar::Node::RuleRhs
  FILE = Lrama::Lexer::GrammarFile.new('binding-node.y', ' ' * 100)

  def self.location(column)
    Lrama::Lexer::Location.new(grammar_file: FILE, first_line: 1, first_column: column, last_line: 1, last_column: column + 1)
  end

  def self.ident(name, column)
    Lrama::Lexer::Token::Ident.new(s_value: name, location: location(column))
  end

  def self.build(entry)
    site = entry.fetch('site')
    value = if entry.fetch('kind') == 'symbol'
      klass = entry['char'] ? Lrama::Lexer::Token::Char : Lrama::Lexer::Token::Ident
      RHS::Symbol.new(token: klass.new(s_value: entry.fetch('name'), location: location(site + 1)), alias_name: entry['alias'], location: location(site))
    else
      tag = entry['tag'] && Lrama::Lexer::Token::Tag.new(s_value: entry['tag'], location: location(site + 2))
      RHS::InstantiateRule.new(name: entry.fetch('name'), args: entry.fetch('args').map { |arg| build(arg) }, alias_name: entry['alias'], lhs_tag: tag, location: location(site))
    end
    value.inline_ancestors = ['origin']
    value
  end

  def self.rule(name, count)
    Lrama::Grammar::Parameterized::Rule.new(name, Array.new(count) { |i| ident("P#{i}", i) }, [])
  end

  class Pool
    attr_reader :nodes, :locations, :tokens, :arrays
    def initialize(params, actuals, query)
      @nodes, @locations, @tokens, @arrays = [], [], [], []
      params.each { |token| add_token(token) }
      actuals.each { |value| add(value) }
      add(query)
    end
    def index(values, value)
      values.index { |entry| entry.equal?(value) }
    end
    def put(values, value)
      values << value unless index(values, value)
    end
    def add_token(token)
      put(@tokens, token)
      put(@locations, token.location)
    end
    def add(value)
      return if index(@nodes, value)
      @nodes << value
      put(@locations, value.location)
      if value.is_a?(RHS::Symbol)
        add_token(value.token)
      else
        put(@arrays, value.args)
        add_token(value.lhs_tag) if value.lhs_tag
        value.args.each { |arg| add(arg) }
      end
    end
    def site(value)
      [value.first_line, value.first_column, value.last_line, value.last_column, index(@locations, value)]
    end
    def token(value)
      value && [value.class.name.split('::').last, value.s_value, site(value.location), index(@tokens, value)]
    end
    def snapshot(value)
      common = [value.name, value.alias_name, site(value.location), value.inline_ancestors, index(@nodes, value)]
      if value.is_a?(RHS::Symbol)
        ['Symbol', *common, token(value.token)]
      else
        ['InstantiateRule', *common, value.size, value.expression, token(value.lhs_tag), index(@arrays, value.args), value.args.map { |arg| snapshot(arg) }]
      end
    end
  end

  def self.observe(entry)
    params = entry.fetch('params').map.with_index { |name, i| ident(name, i) }
    actuals = entry.fetch('actuals').map { |arg| build(arg) }
    actuals[1] = actuals[0] if entry['shared']
    query = build(entry.fetch('query'))
    resolver = Lrama::Grammar::Parameterized::Resolver.new
    [['one', 1], ['one', 2], ['three', 3], ['zero', 0]].each { |name, count| resolver.add_rule(rule(name, count)) }
    resolver.add_rule(rule('X', 1)) if entry.fetch('fallback')
    binding = Lrama::Grammar::Binding.new(params, actuals, resolver)
    pool = Pool.new(params, actuals, query)
    case entry.fetch('edit')
    when 'replace-actual-array'
      actuals[0] = build('kind' => 'symbol', 'name' => 'three', 'site' => 60)
      pool.add(actuals[0])
    when 'append-parameter'
      params << ident('Y', 65)
      pool.add_token(params.last)
      actuals << build('kind' => 'symbol', 'name' => 'B', 'site' => 60)
      pool.add(actuals.last)
    when 'change-resolver'
      resolver.rules.reject! { |candidate| candidate.name == 'one' }
    when 'append-nested-arg'
      value = build('kind' => 'symbol', 'name' => 'B', 'site' => 60)
      actuals[0].args << value
      pool.add(value)
    when 'none'
    else raise 'Unknown edit'
    end
    before = JSON.generate(pool.nodes.map { |value| pool.snapshot(value) })
    formatted = query.is_a?(RHS::InstantiateRule) ? binding.concatenated_args_str(query) : nil
    result = begin
      value = binding.resolve_symbol(query)
      again = binding.resolve_symbol(query)
      { node: pool.snapshot(value), repeated_same: value.equal?(again) }
    rescue StandardError => error
      raise unless error.message.include?("The argument for '")
      { error: error.message }
    end
    raise 'Input nodes mutated' unless before == JSON.generate(pool.nodes.map { |value| pool.snapshot(value) })
    { name: entry.fetch('name'), formatted: formatted, inputs: JSON.parse(before), result: result }
  end
end

records = JSON.parse(File.read('spec/fixtures/vendor/binding/cases.json')).map { |entry| BindingObservations.observe(entry) }
raise 'Incomplete binding corpus' unless records.size == 183
if ARGV.include?('--receipt')
  expected = File.readlines('spec/fixtures/vendor/binding/oracle.jsonl').map { |line| JSON.parse(line) }
  raise 'Source binding observations changed' unless records.map { |record| JSON.parse(record.to_json) } == expected
  puts({ version: 1, tests: [{ id: 'vendor-binding-source', collected: records.size, executed: records.size, passed: records.size, skipped: 0 }] }.to_json)
else
  records.each { |record| puts record.to_json }
end
