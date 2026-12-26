module Lrama
  class Grammar
    module Parameterized
      class Rhs
        property symbols : Array(Node::RuleRhs::Value)
        property action : Node::RuleRhs::Action?
        property precedence_sym : Grammar::Symbol?

        def initialize
          @symbols = [] of Node::RuleRhs::Value
          @action = nil
          @precedence_sym = nil
        end

        def resolve_action(bindings : Grammar::Binding)
          return unless action = @action
          resolved = Lexer::Token::UserCode.new(action.code.s_value, location: action.code.location, native: action.code.native?, native_locals: action.code.native_locals)
          var_to_arg = {} of String => String
          symbols.each do |sym|
            resolved_sym = bindings.resolve_symbol(sym)
            var_to_arg[sym.name] = resolved_sym.name if resolved_sym != sym
          end
          var_to_arg.each do |var, arg|
            resolved.references.each { |ref| ref.name = arg if ref.name == var }
          end
          Node::RuleRhs::Action.new(code: resolved, alias_name: action.alias_name, tag: action.tag, location: action.location)
        end
      end
    end
  end
end
