module Lrama
  class Grammar
    module Inline
      class Resolver
        record Expansion,
          action : Node::RuleRhs::Action,
          stack_action : Node::RuleRhs::Action?,
          midrules : Hash(Int32, Node::RuleRhs::Action)

        record LocationPlan,
          range : LocationRange?,
          replacement : Operand?,
          target : Operand?,
          definition : LocationDefinition?,
          dependencies : Array(LocationDefinition)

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
          expansion = structured_action?(rhs, rule, token) ? plan_action(rhs, index, token, rule) : nil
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
              call = token.is_a?(Node::RuleRhs::InstantiateRule) ? token.expression : token.as(Node::RuleRhs::Symbol).name
              if token.as(Node::RuleRhs::ValueNode).inline_ancestors.includes?(call)
                raise Validator::RecursiveInlineError.new(token.location.generate_error_message("Recursive inline definition detected: #{call}."))
              end
              args = token.is_a?(Node::RuleRhs::InstantiateRule) ? token.args : [] of Node::RuleRhs::Value
              bindings = @rule_builder.parameterized_resolver.bind(rule, args)
              rhs.symbols.each do |sym|
                resolved = bindings.resolve_symbol(sym).dup
                resolved.inline_ancestors = token.as(Node::RuleRhs::ValueNode).inline_ancestors + [call]
                builder.add_rhs(resolved)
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

        private def structured_action?(rhs, rule, token)
          action = rhs.action
          unless action
            return @rule_builder.parameterized_resolver.logical_locations? || implicit_action_needed?(rhs, rule, token)
          end
          return true if empty_inline_action?(action)
          action.code.references.any? { |ref| ref.type.in?({:dollar, :at}) && {"$", rule.name}.includes?(ref.name) }
        end

        private def implicit_action_needed?(rhs, rule, token)
          node = token.as(Node::RuleRhs::Value)
          tag = @rule_builder.parameterized_resolver.explicit_tag(node, rule)
          return true if rhs.symbols.empty? && (tag || !rule.parameters.empty?)
          actions = @rule_builder.rhs.select(Node::RuleRhs::Action)
          if action = @rule_builder.action
            actions << action
          end
          return true if rhs.symbols.size != 1 && !actions.empty?
          names = [node.name, node.alias_name].compact
          actions.any? { |consumer| consumer.code.references.any? { |ref| names.includes?(ref.name) } }
        end

        private def empty_inline_action?(action)
          action.code.s_value.gsub(/\/\*.*?\*\/|\/\/[^\n]*|\s+/m, "").empty?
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
          forwarded = forwarded_position(rhs, token, rule)
          inner = inline_action(rhs, token, forwarded)
          outer = @rule_builder.action
          following = following_actions(index)
          original = outer_program(outer)
          validate_empty_inline_read!(rhs, token, rule, index, original, following)
          zero = empty_value_read?(rhs, index, token, rule, original, following, outer)
          binds = zero || inner.code.references.any? { |ref| ref.type == :dollar && {"$", rule.name}.includes?(ref.name) }
          custom = inner.code.references.any? { |ref| ref.type == :at && {"$", rule.name}.includes?(ref.name) }
          saved = (binds && needs_stack_value?(following, index)) || (custom && needs_saved_location?(following, index))
          value, location, prefix, stack_action, size = inline_value_plan(rhs, index, token, rule, inner, saved, binds, zero, original, forwarded)
          default_value = binds || (forwarded.try { |position| position > 1 } || false)
          program = original.expand(index, size, prefix, value, default_value: default_value, location: location)
          program.validate_tags!(rule.name, token.location) if @rule_builder.parameterized_resolver.union_defined?
          code = PlannedCode.new(program, location: (outer || inner).code.location)
          action = Node::RuleRhs::Action.new(code: code, alias_name: outer.try(&.alias_name), tag: outer.try(&.tag), location: (outer || inner).location)
          midrules = rewrite_midrules(following, original, index, size, value, location, saved, prefix)
          Expansion.new(action, stack_action, midrules)
        end

        private def validate_empty_inline_read!(rhs, token, rule, index, original, following)
          action = rhs.action
          return unless action && rhs.symbols.empty? && empty_inline_action?(action)
          return unless @rule_builder.parameterized_resolver.explicit_tag(token.as(Node::RuleRhs::Value), rule)
          if ([original] + following.values).any? { |program| program.operands.any? { |operand| operand.reference.try { |ref| ref.type == :dollar && ref.index == index + 1 } } }
            raise token.location.generate_error_message("Empty inline rule '#{rule.name}' must assign to $$ before its value can be read.")
          end
        end

        private def inline_action(rhs, token, forwarded)
          inner = rhs.action || Node::RuleRhs::Action.new(code: Lexer::Token::UserCode.new("", location: token.location), location: token.location)
          return inner unless forwarded
          Node::RuleRhs::Action.new(code: Lexer::Token::UserCode.new("", location: inner.code.location), location: inner.location)
        end

        private def forwarded_position(rhs, token, rule)
          forwarded = rhs.forwarded_value(rule.name)
          return unless forwarded
          position, symbol = forwarded
          resolver = @rule_builder.parameterized_resolver
          explicit = resolver.explicit_tag(token.as(Node::RuleRhs::Value), rule)
          return position unless explicit

          args = token.is_a?(Node::RuleRhs::InstantiateRule) ? token.args : [] of Node::RuleRhs::Value
          symbol = resolver.bind(rule, args).resolve_symbol(symbol)
          position if resolver.value_tag(symbol).try(&.member) == explicit.member
        end

        private def rewrite_midrules(following, original, index, size, value, location, saved, prefix)
          following.to_h do |position, previous|
            origin = @rule_builder.rhs[position].as(Node::RuleRhs::Action)
            rewritten = previous.expand(index, size, nil, value, default_value: false, location: location)
            if !saved && (definition = prefix.try(&.location_definition)) && needs_midrule_location?(previous, position, index)
              dependencies = original.location_dependencies(original.previous_location(index))
              rewritten = rewritten.with_location_setup(dependencies + [definition])
            end
            {position, planned_node(rewritten, origin)}
          end
        end

        private def needs_stack_value?(following, index)
          following.values.any? do |program|
            program.operands.any? do |piece|
              piece.reference.try { |ref| ref.type != :at && ref.index == index + 1 }
            end
          end
        end

        private def inline_value_plan(rhs, index, token, rule, inner, saved, binds, zero, original, forwarded)
          local = "yyinline_#{@rule_builder.parameterized_resolver.inline_counter.increment}"
          tag = @rule_builder.parameterized_resolver.explicit_tag(token.as(Node::RuleRhs::Value), rule) || @rule_builder.parameterized_resolver.value_tag(token.as(Node::RuleRhs::Value))
          value = saved ? Operand.slot(index + rhs.symbols.size + 1, tag) : (binds ? Operand.new(local: local, tag: tag) : Operand.slot(index + (forwarded || 1), tag, forwarded: !forwarded.nil?))
          locations = inline_location_plan(index, rhs.symbols.size, local, original, saved)
          symbols = rhs.symbols.map(&.as(Node::RuleRhs::Rhs))
          conversion = forwarding_conversion(rhs, token, rule)
          body = inline_body(inner.code, symbols, rule, index, saved ? nil : local, tag, token.location, locations.target, conversion)
          initial = inline_initial_value(rhs, index, binds, zero, tag)
          saved_program = Program.new([] of Prefix, body, initial, locations.range, locations.dependencies,
            inline_body: true, caller_line: original.body.location.try(&.first_line))
          stack_action = saved ? planned_stack_node(saved_program, token, tag) : nil
          @rule_builder.parameterized_resolver.inline_midrules[token.location] = rule.name if stack_action
          prefix = saved ? nil : Prefix.new(index + rhs.symbols.size, local, initial, body, locations.definition, binds)
          size = rhs.symbols.size + (saved ? 1 : 0)
          {value, locations.replacement, prefix, stack_action, size}
        end

        private def forwarding_conversion(rhs, token, rule)
          forwarded = rhs.forwarded_value(rule.name)
          return unless forwarded
          resolver = @rule_builder.parameterized_resolver
          target = resolver.explicit_tag(token.as(Node::RuleRhs::Value), rule)
          return unless target
          args = token.is_a?(Node::RuleRhs::InstantiateRule) ? token.args : [] of Node::RuleRhs::Value
          source = resolver.value_tag(resolver.bind(rule, args).resolve_symbol(forwarded[1]))
          return unless source && source.member != target.member
          {forwarded[0], source, target}
        end

        private def inline_initial_value(rhs, index, binds, zero, tag)
          return Operand.zero_value(tag) if zero
          Operand.slot(index + 1) if binds && !rhs.symbols.empty?
        end

        private def empty_value_read?(rhs, index, token, rule, original, following, outer)
          return false if rhs.action || !rhs.symbols.empty?
          explicit = rule.tag || (token.is_a?(Node::RuleRhs::InstantiateRule) ? token.lhs_tag : nil)
          return true if index == 0 && default_value?(outer) && (explicit || !rule.parameters.empty?)
          return true if needs_stack_value?(following, index)
          original.operands.any? { |operand| operand.reference.try { |ref| ref.type != :at && ref.index == index + 1 } }
        end

        private def default_value?(outer)
          return true unless outer
          code = outer.code
          code.is_a?(PlannedCode) && !code.program.initial && code.program.body.pieces.all? { |piece| piece.is_a?(String) && piece.empty? }
        end

        private def inline_location_plan(index, size, local, original, saved)
          unless @rule_builder.parameterized_resolver.logical_locations?
            return LocationPlan.new(nil, nil, nil, nil, [] of LocationDefinition)
          end
          location = saved ? Operand.location_slot(index + size + 1) : Operand.local_location("#{local}_loc")
          range = LocationRange.for_range(index, size, original.previous_location(index))
          definition = LocationDefinition.new("#{local}_loc", range)
          target = saved ? Operand.new(Reference.new(type: :at, name: "$", first_column: 0, last_column: 0), location: true) : location
          dependencies = saved ? original.location_dependencies(range.previous) : [] of LocationDefinition
          LocationPlan.new(range, location, target, definition, dependencies)
        end

        private def inline_body(code, symbols, rule, index, local, tag, call_location, location_target, conversion)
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
              location_target || raise "Inline logical location assignment missing its range"
            else
              shifted_inner_operand(ref, index, conversion)
            end
          end
        end

        private def shifted_inner_operand(ref, index, conversion)
          shifted = ref.dup
          shifted.index = shifted.number = (ref.index || raise "Missing inline reference index") + index
          if conversion && ref.type == :dollar && ref.index == conversion[0]
            shifted.ex_tag ||= conversion[1]
            Operand.new(shifted, conversion: conversion[2])
          else
            Operand.new(shifted)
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
                                  location = @rule_builder.parameterized_resolver.logical_locations? ? LocationRange.for_range(position, 0) : nil
                                  Program.new([] of Prefix, text, default_location: location)
                                end
          end
          actions
        end

        private def planned_node(program, origin, tag = origin.tag)
          code = PlannedCode.new(program, location: origin.code.location)
          if origin.is_a?(StackAction)
            StackAction.new(code: code, alias_name: origin.alias_name, tag: tag, location: origin.location)
          else
            Node::RuleRhs::Action.new(code: code, alias_name: origin.alias_name, tag: tag, location: origin.location)
          end
        end

        private def planned_stack_node(program, token, tag)
          code = PlannedCode.new(program, location: token.location)
          StackAction.new(code: code, tag: tag, location: token.location)
        end

        private def outer_program(outer)
          existing = outer.try(&.code)
          return existing.program if existing.is_a?(PlannedCode)
          text = existing ? Text.capture(existing, @rule_builder.rhs, @rule_builder.lhs.try(&.name), @rule_builder.lhs_alias_name) : Text.new([] of String | Operand)
          location = @rule_builder.parameterized_resolver.logical_locations? ? LocationRange.for_range(0, @rule_builder.rhs.size) : nil
          Program.new([] of Prefix, text, default_location: location)
        end

        private def location_successors(index)
          last = index
          values = Set(Int32).new
          while node = @rule_builder.rhs[last + 1]?
            rule = @rule_builder.parameterized_resolver.find_inline(node)
            break unless rule
            last += 1
            values << last + 1 if may_bind_value?(rule)
          end
          {last, values}
        end

        private def may_bind_value?(rule)
          return true unless rule.parameters.empty?
          rule.rhs.any? do |rhs|
            rhs.action || rhs.symbols.empty? || rhs.symbols.any? { |symbol| @rule_builder.parameterized_resolver.find_inline(symbol) }
          end
        end

        private def needs_midrule_location?(program, position, index)
          last, values = location_successors(index)
          return true if position == last + 1
          program.operands.any? do |operand|
            operand.reference.try do |ref|
              number = ref.index
              number && (ref.type == :at ? number.in?(index + 1..last + 1) : values.includes?(number))
            end
          end
        end

        private def needs_saved_location?(following, index)
          following.any? { |position, program| needs_midrule_location?(program, position, index) }
        end
      end
    end
  end
end
