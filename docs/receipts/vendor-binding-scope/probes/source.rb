require 'json'
require File.expand_path('lib/lrama', ARGV.fetch(0))
klass = Lrama::Grammar::Binding
resolver = Lrama::Grammar::Parameterized::Resolver.new
binding = klass.new([], [], resolver)
arity = begin
  klass.new([], [])
  raise 'Expected source constructor to require resolver'
rescue ArgumentError => error
  { class: error.class.name, message: error.message }
end
raise arity.inspect unless arity[:message] == 'wrong number of arguments (given 2, expected 3)'
raise 'Private helper reflection changed' unless binding.send(:build_param_to_arg, [], []) == {}
public_methods = klass.public_instance_methods(false).map(&:to_s).sort
private_methods = klass.private_instance_methods(false).map(&:to_s).sort
raise public_methods.inspect unless public_methods == %w[concatenated_args_str resolve_symbol]
raise private_methods.inspect unless private_methods == %w[build_param_to_arg create_instantiate_rule find_arg_for_param format_args initialize instantiate_rule_arg_names resolve_args resolve_rule_name]
puts JSON.pretty_generate({
  declaration_kinds: [Lrama.class.name, Lrama::Grammar.class.name, klass.class.name],
  constructor_parameters: klass.instance_method(:initialize).parameters,
  public_methods: public_methods, private_methods: private_methods,
  two_argument_constructor: arity, private_send: 'available',
  native_extension_source_semantics_query: binding.respond_to?(:source_semantics?)
})
