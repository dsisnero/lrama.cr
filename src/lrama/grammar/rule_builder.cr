module Lrama
  class Grammar
    class RuleBuilder
      property lhs : Symbol::Id?
      property lhs_location : Lexer::Location?
      property lhs_alias_name : String?
      property line : Int32?
      property? explicit_empty : Bool = false
      getter rule_counter : Counter
      getter midrule_action_counter : Counter
      getter parameterized_resolver : Grammar::Parameterized::Resolver
      getter lhs_tag : Lexer::Token::Tag?
      getter rhs : Array(Node::RuleRhs::Rhs)
      getter action : Node::RuleRhs::Action?
      @trailing_precedence : Bool = false
      property precedence_sym : Grammar::Symbol?
      @replaced_rhs : Array(Symbol::Id)?
      @replaced_rhs_locations : Array(Lexer::Location?)?
      @rules : Array(Grammar::Rule)
      @rule_builders_for_parameterized : Array(RuleBuilder)
      @rule_builders_for_derived_rules : Array(RuleBuilder)
      @parameterized_rules : Array(Grammar::Rule)
      @midrule_action_rules : Array(Grammar::Rule)

      def initialize(
        @rule_counter : Counter,
        @midrule_action_counter : Counter,
        @parameterized_resolver : Grammar::Parameterized::Resolver,
        @position_in_original_rule_rhs : Int32? = nil,
        @lhs_tag : Lexer::Token::Tag? = nil,
        @skip_preprocess_references : Bool = false,
      )
        @lhs = nil
        @lhs_location = nil
        @lhs_alias_name = nil
        @rhs = [] of Node::RuleRhs::Rhs
        @action = nil
        @precedence_sym = nil
        @line = nil
        @rules = [] of Grammar::Rule
        @rule_builders_for_parameterized = [] of RuleBuilder
        @rule_builders_for_derived_rules = [] of RuleBuilder
        @parameterized_rules = [] of Grammar::Rule
        @midrule_action_rules = [] of Grammar::Rule
        @replaced_rhs = nil
        @replaced_rhs_locations = nil
      end

      # Native input adapter; stored identity and source metadata are separate.
      def lhs=(token : Lexer::Token::Base)
        @lhs = Symbol::Id.from_token(token)
        @lhs_location = token.location
        @lhs_alias_name = token.alias_name
      end

      def add_rhs(node : Node::RuleRhs::Rhs)
        @line ||= node.location.first_line
        if node.is_a?(Node::RuleRhs::Empty)
          @explicit_empty = true
        else
          @rhs << node
        end
        @trailing_precedence = false
      end

      def add_rhs(token : Lexer::Token::Base)
        add_rhs(Node::RuleRhs.from_token(token))
      end

      # Native convenience adapter; the model stores Action nodes only.
      def user_code=(code : Lexer::Token::UserCode?)
        add_rhs(Node::RuleRhs.from_token(code)) if code
      end

      def user_code
        action.try(&.code)
      end

      def precedence_sym=(precedence_sym : Grammar::Symbol?)
        @precedence_sym = precedence_sym
        @trailing_precedence = !precedence_sym.nil?
      end

      def complete_input
        if !@trailing_precedence && (last = @rhs.last?).is_a?(Node::RuleRhs::Action)
          @action = last
          @rhs.pop
        end
        freeze_rhs
      end

      def setup_rules
        preprocess_references unless @skip_preprocess_references
        process_rhs
        resolve_inline_rules
        build_rules
      end

      def rules
        @parameterized_rules + @midrule_action_rules + @rules
      end

      def has_inline_rules?
        rhs.any? { |token| @parameterized_resolver.find_inline(token) }
      end

      def self.expand_inline_rules(builders : Array(RuleBuilder)) : Array(RuleBuilder)
        while builders.any?(&.has_inline_rules?)
          builders = builders.flat_map do |builder|
            builder.has_inline_rules? ? Inline::Resolver.new(builder).resolve : [builder]
          end
        end
        builders
      end

      private def freeze_rhs
      end

      private def preprocess_references
        numberize_references
      end

      private def build_rules
        ids = @replaced_rhs
        return if has_inline_rules?

        rule = Rule.new(
          id: @rule_counter.increment_rule_id,
          _lhs: lhs,
          _rhs: ids,
          _lhs_location: lhs_location,
          _rhs_locations: @replaced_rhs_locations,
          lhs_tag: lhs_tag,
          token_code: user_code,
          position_in_original_rule_rhs: @position_in_original_rule_rhs,
          precedence_sym: precedence_sym,
          lineno: line
        )
        @rules = [rule]
        @parameterized_rules = @rule_builders_for_parameterized.flat_map(&.rules)
        @midrule_action_rules = @rule_builders_for_derived_rules.flat_map(&.rules)
        @midrule_action_rules.each { |midrule| midrule.original_rule ||= rule }
      end

      private def process_rhs
        return if @replaced_rhs

        replaced_rhs = [] of Symbol::Id
        replaced_rhs_locations = [] of Lexer::Location?

        rhs.each_with_index do |token, index|
          case token
          when Node::RuleRhs::Symbol
            replaced_rhs << Symbol::Id.from_token(token.token)
            replaced_rhs_locations << token.token.location
          when Node::RuleRhs::InstantiateRule
            replaced_rhs << instantiate_rule(token)
            replaced_rhs_locations << token.location
          when Node::RuleRhs::Action
            rule_builder = if token.is_a?(Inline::StackAction)
                             @parameterized_resolver.inline_stack_builders[token] ||= build_midrule(token, index)
                           else
                             build_midrule(token, index)
                           end
            replaced_rhs << (rule_builder.lhs || raise "Missing midrule LHS")
            replaced_rhs_locations << nil
            @rule_builders_for_derived_rules << rule_builder
          when Node::RuleRhs::Empty
            # No-op
          else
            raise "Unexpected token. #{token}"
          end
        end

        @replaced_rhs = replaced_rhs
        @replaced_rhs_locations = replaced_rhs_locations
      end

      private def instantiate_rule(token : Node::RuleRhs::InstantiateRule)
        if created_lhs = @parameterized_resolver.created_lhs(token)
          return created_lhs
        end
        parameterized_rule = @parameterized_resolver.find_rule(token)
        raise "Unexpected token. #{token}" unless parameterized_rule

        bindings = @parameterized_resolver.bind(parameterized_rule, token.args)
        lhs_id, lhs_tag = @parameterized_resolver.create_lhs(token, bindings.concatenated_args_str(token))
        parameterized_rule.rhs.each do |rhs|
          rule_builder = RuleBuilder.new(
            @rule_counter,
            @midrule_action_counter,
            @parameterized_resolver,
            # Retain the pinned public rule metadata; instance reuse above
            # checks the effective declared/inferred tag returned by create_lhs.
            lhs_tag: token.lhs_tag || parameterized_rule.tag || lhs_tag
          )
          rule_builder.lhs = lhs_id
          rule_builder.lhs_location = token.location
          rule_builder.explicit_empty = rhs.explicit_empty?
          rhs.symbols.each { |sym| rule_builder.add_rhs(bindings.resolve_symbol(sym)) }
          rule_builder.line = line
          rule_builder.precedence_sym = rhs.precedence_sym
          if action = parameterized_action(rhs, bindings, parameterized_rule, rule_builder.lhs_tag, lhs_tag)
            rule_builder.add_rhs(action)
          elsif !rhs.action && rhs.symbols.empty?
            rule_builder.add_parameterized_zero(token.location, lhs_tag)
          end
          rule_builder.complete_input
          RuleBuilder.expand_inline_rules([rule_builder]).each do |expanded|
            expanded.setup_rules
            @rule_builders_for_parameterized << expanded
          end
        end
        lhs_id
      end

      protected def add_parameterized_zero(location, tag)
        return if !tag && @parameterized_resolver.union_defined?
        program = Inline::Program.new([] of Inline::Prefix, Inline::Text.new([] of String | Inline::Operand), Inline::Operand.zero_value(tag))
        code = Inline::PlannedCode.new(program, location: location)
        add_rhs(Node::RuleRhs::Action.new(code: code, location: location))
      end

      private def parameterized_action(rhs, bindings, parameterized_rule, tag, effective_tag)
        if converted = native_forwarding_action(rhs, bindings, parameterized_rule, effective_tag)
          return converted
        end
        if @parameterized_resolver.union_defined? && !tag
          if forwarded = rhs.forwarded_value(parameterized_rule.name)
            # A whole default value needs no union member read. Retain the
            # current pin's other explicit-action projections until migration.
            if forwarded[0] == 1
              return
            end
            unless @parameterized_resolver.value_tag(bindings.resolve_symbol(forwarded[1]))
              code = Inline::PlannedCode.new(Inline::Program.new([] of Inline::Prefix,
                Inline::Text.new([] of String | Inline::Operand), Inline::Operand.slot(forwarded[0])),
                location: rhs.action.try(&.code.location))
              origin = rhs.action || raise "Missing forwarding action"
              return Node::RuleRhs::Action.new(code: code, alias_name: origin.alias_name, tag: origin.tag, location: origin.location)
            end
          end
        end
        rhs.resolve_action(bindings)
      end

      private def native_forwarding_action(rhs, bindings, rule, target)
        forwarded = rhs.forwarded_value(rule.name)
        return unless forwarded && target
        source = @parameterized_resolver.value_tag(bindings.resolve_symbol(forwarded[1]))
        return unless source && source.member != target.member
        return unless [source, target].all? { |tag| Inline::Operand::NATIVE_VALUE_TYPES.includes?(tag.member) }

        action = rhs.action || raise "Missing forwarding action"
        body = Inline::Text.capture(action.code, rhs.symbols.map(&.as(Node::RuleRhs::Rhs)), rule.name).rewrite do |operand|
          ref = operand.reference || raise "Missing forwarding reference"
          resolved = ref.dup
          resolved.ex_tag = ref.name == "$" ? target : source
          Inline::Operand.new(resolved, conversion: ref.name == "$" ? nil : target)
        end
        code = Inline::PlannedCode.new(Inline::Program.new([] of Inline::Prefix, body), location: action.code.location)
        Node::RuleRhs::Action.new(code: code, alias_name: action.alias_name, tag: action.tag, location: action.location)
      end

      private def build_midrule(token : Node::RuleRhs::Action, index : Int32)
        prefix = token.code.referred? ? "@" : "$@"
        tag = token.tag || lhs_tag
        new_token = Symbol::Id.new(name: "#{prefix}#{@midrule_action_counter.increment}", kind: :ident)
        builder = RuleBuilder.new(@rule_counter, @midrule_action_counter, @parameterized_resolver,
          index, lhs_tag: tag, skip_preprocess_references: true)
        builder.lhs = new_token
        builder.add_rhs(token)
        builder.complete_input
        builder.setup_rules
        builder
      end

      private def resolve_inline_rules
        while @rule_builders_for_parameterized.any?(&.has_inline_rules?)
          @rule_builders_for_parameterized = @rule_builders_for_parameterized.flat_map do |rule_builder|
            if rule_builder.has_inline_rules?
              inlined_builders = Inline::Resolver.new(rule_builder).resolve
              inlined_builders.each(&.setup_rules)
              inlined_builders
            else
              [rule_builder]
            end
          end
        end
      end

      private def numberize_references
        (rhs + [action]).compact.each_with_index(1) do |node, index|
          next unless node.is_a?(Node::RuleRhs::Action)
          token = node.code
          token.references.each do |ref|
            if (ref_name = ref.name) && !ref.number
              if ref_name == "$"
                ref.name = "$"
              else
                candidates = ([lhs] + rhs).each_with_index.select do |candidate, _|
                  referred_by?(candidate, ref_name)
                end.to_a
                token.invalid_ref(ref, "Referring symbol `#{ref_name}` is duplicated.") if candidates.size >= 2
                unless referring_symbol = candidates.first?
                  token.invalid_ref(ref, "Referring symbol `#{ref_name}` is not found.")
                end
                if referring_symbol[1] == 0
                  ref.name = "$"
                else
                  ref.number = referring_symbol[1]
                end
              end
            end
            ref.index = ref.number if ref.number
            next if ref.type == :at
            mark_rhs_reference(token, ref, index)
          end
        end
      end

      private def mark_rhs_reference(token, ref, index)
        return unless ref_index = ref.index
        token.invalid_ref(ref, "Can not refer following component. #{ref.index} >= #{index}.") if ref_index >= index
        mark_rhs_node_referred(rhs[ref_index - 1]) if ref_index > 0
      end

      private def mark_rhs_node_referred(node : Node::RuleRhs::Rhs)
        node.code.referred = true if node.is_a?(Node::RuleRhs::Action)
      end

      private def referred_by?(node, name : String) : Bool
        case node
        when Symbol::Id
          node.name == name || lhs_alias_name == name
        when Node::RuleRhs::Symbol, Node::RuleRhs::InstantiateRule
          node.name == name || node.alias_name == name
        when Node::RuleRhs::Action
          node.code.s_value == name || node.alias_name == name
        else
          false
        end
      end
    end
  end
end
