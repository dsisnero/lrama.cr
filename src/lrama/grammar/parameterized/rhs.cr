module Lrama
  class Grammar
    module Parameterized
      class Rhs
        property? explicit_empty : Bool = false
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
          resolved = Lexer::Token::UserCode.new(action.code.s_value, location: action.code.location)
          var_to_arg = {} of String => String
          symbols.each do |sym|
            resolved_sym = bindings.resolve_symbol(sym)
            var_to_arg[sym.name] = resolved_sym.name if resolved_sym != sym
          end
          var_to_arg.each do |var, arg|
            resolved.references.each { |ref| ref.name = arg if ref.name == var }
          end
          if bindings.source_semantics?
            action.code.references.zip(resolved.references).each do |original, target|
              if position = source_position(original, "$")
                target.number = position
              end
            end
          end
          Node::RuleRhs::Action.new(code: resolved, alias_name: action.alias_name, tag: action.tag, location: action.location)
        end

        def forwarded_value(rule_name : String) : Tuple(Int32, Node::RuleRhs::Value)?
          code = @action.try(&.code)
          return unless code && code.references.size == 2
          refs = code.references
          return unless refs.all? { |ref| ref.type == :dollar && !ref.ex_tag }
          return unless {"$", rule_name}.includes?(refs.first.name)
          text = code.s_value
          refs.reverse_each { |ref| text = text[0...ref.first_column] + "VALUE" + text[ref.last_column..] }
          return unless /\A\s*VALUE\s*=\s*VALUE\s*;?\s*\z/.matches?(text)
          position = source_position(refs.last, rule_name)
          return unless position && position >= 1 && position <= @symbols.size
          {position, @symbols[position - 1]}
        end

        private def source_position(ref, rule_name)
          position = ref.number
          name = ref.name
          return position unless name
          return if {"$", rule_name}.includes?(name)
          symbols.each_with_index do |symbol, index|
            next unless symbol.alias_name == name || symbol.name == name
            return if position
            position = index + 1
          end
          position
        end
      end
    end
  end
end
