require "../../../src/lrama"
binding = Lrama::Grammar::Binding.new([] of Lrama::Lexer::Token::Base, [] of Lrama::Grammar::Node::RuleRhs::Value)
binding.send(:build_param_to_arg, [] of Lrama::Lexer::Token::Base, [] of Lrama::Grammar::Node::RuleRhs::Value)
