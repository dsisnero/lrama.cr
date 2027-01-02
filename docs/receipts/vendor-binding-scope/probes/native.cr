require "../../../src/lrama"
require "json"

params = [] of Lrama::Lexer::Token::Base
args = [] of Lrama::Grammar::Node::RuleRhs::Value
legacy = Lrama::Grammar::Binding.new(params, args)
source_mode = Lrama::Grammar::Binding.new(params, args, Lrama::Grammar::Parameterized::Resolver.new)
raise "Legacy/source mode boundary changed" if legacy.source_semantics? || !source_mode.source_semantics?
puts({two_argument_constructor: "accepted", legacy_source_semantics: legacy.source_semantics?, resolver_source_semantics: source_mode.source_semantics?}.to_json)
