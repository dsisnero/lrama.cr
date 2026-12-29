module Lrama
  class Grammar
    module Inline
      class Resolver
        record Expansion,
          action : Node::RuleRhs::Action,
          stack_action : Node::RuleRhs::Action?,
          midrules : Hash(Int32, Node::RuleRhs::Action)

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
          expansion = structured_action?(rhs, rule) ? plan_action(rhs, index, token, rule) : nil
          resolve_rhs(builder, rhs, index, token, rule, expansion)
          builder.lhs = @rule_builder.lhs
          builder.lhs_location = @rule_builder.lhs_location
          builder.lhs_alias_name = @rule_builder.lhs_alias_name
          builder.line = @rule_builder.line
          builder.precedence_sym = @rule_builder.precedence_sym
          if action = expansion ? expansion.action : replace_action(rhs, index)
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
          expansion : Expansion?,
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
              if stack_action = expansion.try(&.stack_action)
                builder.add_rhs(stack_action)
              end
            elsif midrule = expansion.try(&.midrules[idx]?)
              builder.add_rhs(midrule)
            else
              builder.add_rhs(tok)
            end
          end
        end

        private def structured_action?(rhs, rule)
          rhs.action.try(&.code.references.any? { |ref| ref.type == :dollar && {"$", rule.name}.includes?(ref.name) }) || false
        end

        private def replace_action(rhs : Grammar::Parameterized::Rhs, index : Int32)
          action = @rule_builder.action
          rhs_action = rhs.action
          if action && (existing = action.code).is_a?(PlannedCode) && !rhs_action
            raise "Empty inline values require structured zero-value transport" if rhs.symbols.empty?
            code = PlannedCode.new(existing.program.expand(index, rhs.symbols.size, nil, Operand.slot(index + 1)), location: existing.location)
            return Node::RuleRhs::Action.new(code: code, alias_name: action.alias_name, tag: action.tag, location: action.location)
          end
          return action unless action && rhs_action
          raise "Expression inline expansion after a planned action requires structured lowering" if action.code.is_a?(PlannedCode)
          replace_expression(action, rhs_action, rhs, index)
        end

        # Retain the expression contract of the currently pinned stdlib until
        # the reviewed baseline migration replaces it with statement actions.
        private def replace_expression(action, rhs_action, rhs, index)
          inline_index = index + 1
          offset = rhs.symbols.size - 1
          code = action.code.s_value
          action.code.references.reverse_each do |ref|
            ref_index = ref.index
            next unless ref_index && ref_index >= inline_index
            reference = code[ref.first_column...ref.last_column]
            replacement = if ref.type == :dollar && ref_index == inline_index
                            rhs_action.code.s_value
                          else
                            reference.sub(/\d+\z/, (ref_index + offset).to_s)
                          end
            code = code[0...ref.first_column] + replacement + code[ref.last_column..]
          end
          resolved = Lexer::Token::UserCode.new(code, location: action.code.location)
          Node::RuleRhs::Action.new(code: resolved, alias_name: action.alias_name, tag: action.tag, location: action.location)
        end

        private def plan_action(rhs, index, token, rule)
          inner = rhs.action || raise "Inline action missing"
          outer = @rule_builder.action
          following = following_actions(index)
          saved = needs_stack_value?(following, index)
          value, prefix, stack_action, size = inline_value_plan(rhs, index, token, rule, inner, saved)
          program = outer_program(outer).expand(index, size, prefix, value)
          program.validate_tags!(rule.name, token.location) if @rule_builder.parameterized_resolver.union_defined?
          code = PlannedCode.new(program, location: (outer || inner).code.location)
          action = Node::RuleRhs::Action.new(code: code, alias_name: outer.try(&.alias_name), tag: outer.try(&.tag), location: (outer || inner).location)
          midrules = following.to_h do |position, previous|
            origin = @rule_builder.rhs[position].as(Node::RuleRhs::Action)
            {position, planned_node(previous.expand(index, size, nil, value, default_value: false), origin)}
          end
          Expansion.new(action, stack_action, midrules)
        end

        private def needs_stack_value?(following, index)
          following.values.any? do |program|
            program.body.pieces.any? do |piece|
              piece.is_a?(Operand) && piece.reference.try { |ref| ref.type != :at && ref.index == index + 1 }
            end
          end
        end

        private def inline_value_plan(rhs, index, token, rule, inner, saved)
          local = "yyinline_#{@rule_builder.parameterized_resolver.inline_counter.increment}"
          tag = token.is_a?(Node::RuleRhs::InstantiateRule) ? token.lhs_tag || rule.tag : rule.tag
          value = saved ? Operand.slot(index + rhs.symbols.size + 1, tag) : Operand.new(local: local, tag: tag)
          symbols = rhs.symbols.map(&.as(Node::RuleRhs::Rhs))
          body = inline_body(inner.code, symbols, rule, index, saved ? nil : local, tag, token.location)
          initial = rhs.symbols.empty? ? nil : Operand.slot(index + 1)
          stack_action = saved ? planned_stack_node(Program.new([] of Prefix, body, initial), token, tag) : nil
          prefix = saved ? nil : Prefix.new(index + rhs.symbols.size, local, initial, body)
          size = rhs.symbols.size + (saved ? 1 : 0)
          {value, prefix, stack_action, size}
        end

        private def inline_body(code, symbols, rule, index, local, tag, call_location)
          Text.capture(code, symbols, rule.name).rewrite do |operand|
            ref = operand.reference || raise "Missing user reference"
            if ref.type == :dollar && ref.name == "$"
              value_tag = ref.ex_tag.as?(Lexer::Token::Tag) || tag
              if @rule_builder.parameterized_resolver.union_defined? && !value_tag
                raise call_location.generate_error_message("Tag is not specified for inline rule '#{rule.name}'")
              end
              if local
                Operand.new(local: local, tag: value_tag)
              else
                target = ref.dup
                target.ex_tag = value_tag
                Operand.new(target)
              end
            elsif ref.name == "$"
              raise "Inline logical location assignments require structured location transport"
            else
              shifted = ref.dup
              shifted.index = shifted.number = (ref.index || raise "Missing inline reference index") + index
              Operand.new(shifted)
            end
          end
        end

        private def following_actions(index)
          actions = {} of Int32 => Program
          @rule_builder.rhs.each_with_index do |node, position|
            next unless position > index && node.is_a?(Node::RuleRhs::Action)
            code = node.code
            actions[position] = if code.is_a?(PlannedCode)
                                  code.program
                                else
                                  text = Text.capture(code, @rule_builder.rhs, @rule_builder.lhs.try(&.name), @rule_builder.lhs_alias_name, position: position + 1)
                                  Program.new([] of Prefix, text)
                                end
          end
          actions
        end

        private def planned_node(program, origin, tag = origin.tag)
          code = PlannedCode.new(program, location: origin.code.location)
          Node::RuleRhs::Action.new(code: code, alias_name: origin.alias_name, tag: tag, location: origin.location)
        end

        private def planned_stack_node(program, token, tag)
          code = PlannedCode.new(program, location: token.location)
          Node::RuleRhs::Action.new(code: code, tag: tag, location: token.location)
        end

        private def outer_program(outer)
          existing = outer.try(&.code)
          return existing.program if existing.is_a?(PlannedCode)
          text = existing ? Text.capture(existing, @rule_builder.rhs, @rule_builder.lhs.try(&.name), @rule_builder.lhs_alias_name) : Text.new([] of String | Operand)
          Program.new([] of Prefix, text)
        end
      end
    end
  end
end
