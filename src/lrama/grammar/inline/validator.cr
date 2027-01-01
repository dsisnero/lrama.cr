require "set"

module Lrama
  class Grammar
    module Inline
      class Validator
        class RecursiveInlineError < Exception
        end

        class StartSymbolInlineError < Exception
        end

        def initialize(@parameterized_resolver : Parameterized::Resolver, @start_nterm : Lexer::Token::Base? = nil)
        end

        def validate!(*, no_inline : Bool = false)
          inline_rules = @parameterized_resolver.rules.select(&.inline?)
          validate_no_start_symbol_inline(inline_rules)
          return if no_inline

          visiting = [] of Parameterized::Rule
          used_parameters = {} of Parameterized::Rule => Set(String)
          inline_rules.each { |rule| check_recursion(rule, visiting, used_parameters) }
        end

        private def validate_no_start_symbol_inline(inline_rules)
          return unless start = @start_nterm
          name = start.text_value
          return unless inline_rules.any? { |rule| rule.name == name && rule.parameters.empty? }
          location = start.location || raise "Start symbol location missing"
          raise StartSymbolInlineError.new(location.generate_error_message("Start symbol '#{name}' cannot be declared as inline."))
        end

        private def check_recursion(rule, visiting, used_parameters) : Set(String)
          if parameters = used_parameters[rule]?
            return parameters
          end
          visiting << rule
          parameters = Set(String).new
          rule.rhs.each do |rhs|
            rhs.symbols.each { |symbol| parameters.concat(check_symbol(symbol, visiting, used_parameters)) }
          end
          visiting.pop
          used_parameters[rule] = parameters
        end

        private def check_symbol(symbol : Node::RuleRhs::Value, visiting, used_parameters) : Set(String)
          caller = visiting.last
          if caller.parameters.any? { |parameter| parameter.text_value == symbol.name }
            return Set{symbol.name} unless symbol.is_a?(Node::RuleRhs::InstantiateRule)
            return symbol.args.each_with_object(Set(String).new) do |argument, parameters|
              parameters.concat(check_symbol(argument, visiting, used_parameters))
            end
          end

          return Set(String).new unless referenced_rule = @parameterized_resolver.find_inline(symbol)
          if visiting.includes?(referenced_rule)
            path = (visiting.map(&.name) + [referenced_rule.name]).join(" -> ")
            raise RecursiveInlineError.new(symbol.location.generate_error_message("Recursive inline definition detected: #{path}."))
          end
          parameters = check_recursion(referenced_rule, visiting, used_parameters)
          return Set(String).new unless symbol.is_a?(Node::RuleRhs::InstantiateRule)
          referenced_rule.parameters.each_with_index.each_with_object(Set(String).new) do |(parameter, index), result|
            next unless parameters.includes?(parameter.text_value)
            result.concat(check_symbol(symbol.args[index], visiting, used_parameters))
          end
        end
      end
    end
  end
end
