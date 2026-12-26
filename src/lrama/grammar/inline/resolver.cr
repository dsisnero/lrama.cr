module Lrama
  class Grammar
    module Inline
      class Resolver
        def initialize(@rule_builder : Grammar::RuleBuilder)
        end

        def resolve
          resolved_builders = [] of Grammar::RuleBuilder
          @rule_builder.rhs.each_with_index do |token, index|
            if rule = @rule_builder.parameterized_resolver.find_inline(token)
              rule.rhs.each do |rhs|
                resolved_builders << build_rule(rhs, token, index, rule)
              end
              break
            end
          end
          resolved_builders
        end

        private def build_rule(
          rhs : Grammar::Parameterized::Rhs,
          token : Node::RuleRhs::Rhs,
          index : Int32,
          rule : Grammar::Parameterized::Rule,
        )
          builder = Grammar::RuleBuilder.new(
            @rule_builder.rule_counter,
            @rule_builder.midrule_action_counter,
            @rule_builder.parameterized_resolver,
            lhs_tag: @rule_builder.lhs_tag
          )
          resolve_rhs(builder, rhs, index, token, rule)
          builder.lhs = @rule_builder.lhs
          builder.lhs_location = @rule_builder.lhs_location
          builder.lhs_alias_name = @rule_builder.lhs_alias_name
          builder.line = @rule_builder.line
          builder.precedence_sym = @rule_builder.precedence_sym
          if action = replace_action(rhs, index)
            builder.add_rhs(action)
          end
          builder.complete_input
          builder
        end

        private def resolve_rhs(
          builder : Grammar::RuleBuilder,
          rhs : Grammar::Parameterized::Rhs,
          index : Int32,
          token : Node::RuleRhs::Rhs,
          rule : Grammar::Parameterized::Rule,
        )
          @rule_builder.rhs.each_with_index do |tok, idx|
            if idx == index
              rhs.symbols.each do |sym|
                if token.is_a?(Node::RuleRhs::InstantiateRule)
                  bindings = Grammar::Binding.new(rule.parameters, token.args)
                  builder.add_rhs(bindings.resolve_symbol(sym))
                else
                  builder.add_rhs(sym)
                end
              end
            else
              builder.add_rhs(tok)
            end
          end
        end

        private def replace_action(rhs : Grammar::Parameterized::Rhs, index : Int32)
          action = @rule_builder.action
          rhs_action = rhs.action
          return action unless action && rhs_action
          inline_index = index + 1
          offset = rhs.symbols.size - 1
          code = action.code.s_value
          action.code.references.reverse_each do |ref|
            ref_index = ref.index
            next unless ref_index && ref_index >= inline_index
            reference = code[ref.first_column...ref.last_column]
            replacement = if ref.type == :dollar && ref_index == inline_index
                            shift_action_code(rhs_action.code, inline_index - 1)
                          else
                            reference.sub(/\d+\z/, (ref_index + offset).to_s)
                          end
            code = code[0...ref.first_column] + replacement + code[ref.last_column..]
          end
          resolved = Lexer::Token::UserCode.new(code, location: action.code.location, native: action.code.native?, native_locals: action.code.native_locals + rhs_action.code.native_locals)
          Node::RuleRhs::Action.new(code: resolved, alias_name: action.alias_name, tag: action.tag, location: action.location)
        end

        private def shift_action_code(code : Lexer::Token::UserCode, shift : Int32) : String
          return code.s_value if shift == 0
          text = code.s_value.dup
          code.references.reverse_each do |ref|
            start = ref.first_column
            finish = ref.last_column
            reference = text[start...finish]
            digits = reference[/\d+\z/]?
            next unless digits
            replacement = reference.sub(/\d+\z/, (digits.to_i + shift).to_s)
            text = text[0...start] + replacement + text[finish..]
          end
          text
        end
      end
    end
  end
end
