require "json"
require "../../src/lrama"

module VendorBindingObservation
  alias Value = Lrama::Grammar::Node::RuleRhs::Value
  alias SymbolNode = Lrama::Grammar::Node::RuleRhs::Symbol
  alias CallNode = Lrama::Grammar::Node::RuleRhs::InstantiateRule
  alias Token = Lrama::Lexer::Token::Base
  alias Location = Lrama::Lexer::Location

  FILE = Lrama::Lexer::GrammarFile.new("binding-node.y", " " * 100)

  def self.location(column)
    Location.new(FILE, 1, column, 1, column + 1)
  end

  def self.ident(name, column)
    Lrama::Lexer::Token::Ident.new(name, location(column))
  end

  def self.build(entry : JSON::Any) : Value
    site = entry["site"].as_i
    value = if entry["kind"].as_s == "symbol"
              token = if entry["char"]?.try(&.as_bool)
                        Lrama::Lexer::Token::Char.new(entry["name"].as_s, location(site + 1))
                      else
                        ident(entry["name"].as_s, site + 1)
                      end
              SymbolNode.new(token: token, alias_name: entry["alias"]?.try(&.as_s?), location: location(site))
            else
              tag = entry["tag"]?.try(&.as_s?).try { |name| Lrama::Lexer::Token::Tag.new(name, location(site + 2)) }
              CallNode.new(name: entry["name"].as_s, args: entry["args"].as_a.map { |arg| build(arg) }, alias_name: entry["alias"]?.try(&.as_s?), lhs_tag: tag, location: location(site))
            end
    value.inline_ancestors = ["origin"]
    value
  end

  def self.rule(name, count)
    params = Array.new(count) { |index| ident("P#{index}", index).as(Token) }
    Lrama::Grammar::Parameterized::Rule.new(name, params, [] of Lrama::Grammar::Parameterized::Rhs)
  end

  class Pool
    getter nodes = [] of Value
    getter locations = [] of Location
    getter tokens = [] of Token
    getter arrays = [] of Array(Value)

    def initialize(params, actuals, query)
      params.each { |value| add_token(value) }
      actuals.each { |value| add(value) }
      add(query)
    end

    def index(values, value)
      values.index(&.same?(value))
    end

    def put(values, value)
      values << value unless index(values, value)
    end

    def add_token(value)
      put(@tokens, value)
      put(@locations, value.location!)
    end

    def add(value : Value)
      return if index(@nodes, value)
      @nodes << value
      put(@locations, value.location)
      case value
      when SymbolNode
        add_token(value.token)
      when CallNode
        put(@arrays, value.args)
        value.lhs_tag.try { |tag| add_token(tag) }
        value.args.each { |arg| add(arg) }
      end
    end

    def site(value : Location)
      {value.first_line, value.first_column, value.last_line, value.last_column, index(@locations, value)}
    end

    def token(value : Token?) : JSON::Any
      value ? JSON.parse({value.class.name.split("::").last, value.s_value, site(value.location!), index(@tokens, value)}.to_json) : JSON::Any.new(nil)
    end

    def snapshot(value : Value) : JSON::Any
      common = JSON.parse({value.name, value.alias_name, site(value.location), value.inline_ancestors, index(@nodes, value)}.to_json).as_a
      case value
      when SymbolNode
        JSON::Any.new([JSON::Any.new("Symbol")] + common + [token(value.token)])
      when CallNode
        tail = JSON.parse({value.size, value.expression, token(value.lhs_tag), index(@arrays, value.args), value.args.map { |arg| snapshot(arg) }}.to_json).as_a
        JSON::Any.new([JSON::Any.new("InstantiateRule")] + common + tail)
      else
        raise "Unknown node"
      end
    end
  end

  def self.edit(entry, params, actuals, resolver, pool)
    case entry["edit"].as_s
    when "replace-actual-array"
      actuals[0] = build(JSON.parse({kind: "symbol", name: "three", site: 60}.to_json))
      pool.add(actuals[0])
    when "append-parameter"
      params << ident("Y", 65)
      pool.add_token(params.last)
      actuals << build(JSON.parse({kind: "symbol", name: "B", site: 60}.to_json))
      pool.add(actuals.last)
    when "change-resolver"
      resolver.rules.reject! { |candidate| candidate.name == "one" }
    when "append-nested-arg"
      value = build(JSON.parse({kind: "symbol", name: "B", site: 60}.to_json))
      actuals[0].as(CallNode).args << value
      pool.add(value)
    when "none"
    else
      raise "Unknown edit"
    end
  end

  def self.observe(entry) : JSON::Any
    params = entry["params"].as_a.map_with_index { |name, index| ident(name.as_s, index).as(Token) }
    actuals = entry["actuals"].as_a.map { |arg| build(arg) }
    actuals[1] = actuals[0] if entry["shared"]?.try(&.as_bool)
    query = build(entry["query"])
    resolver = Lrama::Grammar::Parameterized::Resolver.new
    [{"one", 1}, {"one", 2}, {"three", 3}, {"zero", 0}].each { |name, count| resolver.add_rule(rule(name, count)) }
    resolver.add_rule(rule("X", 1)) if entry["fallback"].as_bool
    binding = Lrama::Grammar::Binding.new(params, actuals, resolver)
    pool = Pool.new(params, actuals, query)
    edit(entry, params, actuals, resolver, pool)
    before = pool.nodes.map { |input_node| pool.snapshot(input_node) }.to_json
    formatted = query.is_a?(CallNode) ? binding.concatenated_args_str(query) : nil
    result = begin
      value = binding.resolve_symbol(query)
      again = binding.resolve_symbol(query)
      JSON.parse({node: pool.snapshot(value), repeated_same: value.same?(again)}.to_json)
    rescue ex
      raise ex unless (ex.message || "").includes?("The argument for '")
      JSON.parse({error: ex.message}.to_json)
    end
    raise "Input nodes mutated" unless before == pool.nodes.map { |input_node| pool.snapshot(input_node) }.to_json
    JSON.parse({name: entry["name"], formatted: formatted, inputs: JSON.parse(before), result: result}.to_json)
  end

  def self.records
    result = JSON.parse(File.read("spec/fixtures/vendor/binding/cases.json")).as_a.map { |entry| observe(entry) }
    raise "Incomplete binding corpus" unless result.size == 183
    result
  end
end
