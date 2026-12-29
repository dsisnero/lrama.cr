module Lrama
  class Grammar
    class Binding
      @param_to_arg : Hash(String, Node::RuleRhs::Value?)

      def initialize(params : Array(Lexer::Token::Base), actual_args : Array(Node::RuleRhs::Value), @resolver : Parameterized::Resolver? = nil)
        @param_to_arg = params.each_with_index.to_h { |param, index| {param.text_value, actual_args[index]?} }
      end

      def source_semantics?
        !@resolver.nil?
      end

      def resolve_symbol(sym : Node::RuleRhs::Value) : Node::RuleRhs::Value
        case sym
        when Node::RuleRhs::InstantiateRule
          Node::RuleRhs::InstantiateRule.new(
            name: resolve_rule_name(sym), alias_name: sym.alias_name, location: sym.location,
            args: sym.args.map { |arg| resolve_symbol(arg) }, lhs_tag: sym.lhs_tag
          )
        when Node::RuleRhs::Symbol
          if arg = @param_to_arg[sym.name]?
            case arg
            when Node::RuleRhs::InstantiateRule
              Node::RuleRhs::InstantiateRule.new(name: arg.name, alias_name: sym.alias_name, location: arg.location, args: arg.args, lhs_tag: arg.lhs_tag)
            when Node::RuleRhs::Symbol
              Node::RuleRhs::Symbol.new(token: arg.token, alias_name: sym.alias_name, location: arg.location)
            else
              raise "Unknown parameterized rule argument: #{arg}"
            end
          else
            sym
          end
        else
          raise "Unknown parameterized rule symbol: #{sym}"
        end
      end

      def concatenated_args_str(node : Node::RuleRhs::InstantiateRule)
        names = node.args.flat_map do |arg|
          resolved = source_semantics? ? arg : resolve_symbol(arg)
          if resolved.is_a?(Node::RuleRhs::InstantiateRule)
            [resolved.name] + resolved.args.map(&.name)
          else
            [resolved.name]
          end
        end
        "#{node.name}_#{names.join('_')}"
      end

      private def resolve_rule_name(node : Node::RuleRhs::InstantiateRule)
        resolver = @resolver
        argument = @param_to_arg[node.name]?
        return node.name unless resolver && argument
        if argument.is_a?(Node::RuleRhs::Symbol) && resolver.applicable?(argument.name)
          count = node.args.size
          return argument.name if resolver.accepts?(argument.name, count)
          raise argument.location.generate_error_message("The argument for '#{node.name}' is called with #{count} argument#{count == 1 ? "" : "s"}. #{resolver.arity_message(argument.name, count)}")
        end
        return node.name if resolver.applicable?(node.name)
        raise argument.location.generate_error_message("The argument for '#{node.name}' must be the name of a parameterized rule.")
      end
    end
  end
end
