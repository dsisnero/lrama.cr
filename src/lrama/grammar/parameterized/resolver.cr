module Lrama
  class Grammar
    module Parameterized
      class Resolver
        MAX_INSTANCE_SIZE = 200

        property rules : Array(Rule)
        property created_lhs_list : Array(Grammar::Symbol::Id)
        getter inline_midrules = {} of Lexer::Location => String
        getter inline_counter = Counter.new(1)
        property? union_defined : Bool = false
        property? logical_locations : Bool = false
        getter inline_stack_builders = {} of Inline::StackAction => Grammar::RuleBuilder
        property declared_tags = {} of String => Lexer::Token::Tag?
        getter instantiations = {} of String => Node::RuleRhs::InstantiateRule
        getter reserved_names = Set(String).new
        @created_instances = {} of String => Tuple(Grammar::Symbol::Id, Lexer::Token::Tag?)

        def initialize
          @rules = [] of Rule
          @created_lhs_list = [] of Grammar::Symbol::Id
        end

        def add_rule(rule : Rule)
          @rules << rule
        end

        def find_rule(token : Node::RuleRhs::InstantiateRule)
          select_rules(@rules, token).last
        end

        def find_inline(token : Node::RuleRhs::Rhs)
          return unless token.is_a?(Node::RuleRhs::Symbol) || token.is_a?(Node::RuleRhs::InstantiateRule)
          validate_size(token)
          arity = token.is_a?(Node::RuleRhs::InstantiateRule) ? token.args.size : 0
          find_inline_by_name(token.name, arity)
        end

        def find_inline_by_name(name : String, arity : Int32)
          rule = @rules.reverse.find { |candidate| candidate.name == name && candidate.required_parameters_count == arity }
          rule if rule.try(&.inline?)
        end

        def bind(rule : Rule, args : Array(Node::RuleRhs::Value))
          Binding.new(rule.parameters, args, self)
        end

        def applicable?(name : String)
          @rules.any? { |rule| rule.name == name && !rule.parameters.empty? }
        end

        def accepts?(name : String, count : Int32)
          @rules.any? { |rule| rule.name == name && rule.required_parameters_count == count }
        end

        def arity_message(name : String, count : Int32)
          counts = @rules.select { |rule| rule.name == name && !rule.parameters.empty? }.map(&.required_parameters_count).uniq!.sort!
          expected = [counts[0...-1].join(", "), counts.last.to_s].reject(&.empty?).join(" or ")
          "`#{name}` takes #{expected} argument#{counts == [1] ? "" : "s"}, but #{count} #{count == 1 ? "is" : "are"} given"
        end

        def explicit_tag(node : Node::RuleRhs::Value, rule : Rule)
          tag = node.is_a?(Node::RuleRhs::InstantiateRule) ? node.lhs_tag : nil
          tag || rule.tag || (rule.parameters.empty? ? @declared_tags[rule.name]? : nil)
        end

        def value_tag(node : Node::RuleRhs::Value) : Lexer::Token::Tag?
          tags = value_tags(node, Set(String).new).uniq(&.member)
          tags.first if tags.size == 1
        end

        private def value_tags(node : Node::RuleRhs::Value, visited : Set(String)) : Array(Lexer::Token::Tag)
          validate_size(node)
          args = node.is_a?(Node::RuleRhs::InstantiateRule) ? node.args : [] of Node::RuleRhs::Value
          rule = @rules.reverse.find { |candidate| candidate.name == node.name && candidate.required_parameters_count == args.size }
          tag = rule ? explicit_tag(node, rule) : @declared_tags[node.name]?
          return [tag] if tag
          key = node.is_a?(Node::RuleRhs::InstantiateRule) ? node.expression : node.name
          return [] of Lexer::Token::Tag unless rule && visited.add?(key)
          bindings = bind(rule, args)
          rule.rhs.flat_map do |rhs|
            if forwarded = rhs.forwarded_value(rule.name)
              value_tags(bindings.resolve_symbol(forwarded[1]), visited)
            else
              [] of Lexer::Token::Tag
            end
          end
        end

        private def validate_size(node)
          if node.is_a?(Node::RuleRhs::InstantiateRule) && node.size > MAX_INSTANCE_SIZE
            raise node.location.generate_error_message("Expansion of parameterized rule `#{node.name}` exceeds #{MAX_INSTANCE_SIZE} symbols")
          end
        end

        def created_lhs(lhs_s_value : String)
          @created_lhs_list.reverse.find { |created_lhs| created_lhs.name == lhs_s_value }
        end

        def created_lhs(node : Node::RuleRhs::InstantiateRule)
          entry = @created_instances[node.expression]?
          return unless entry
          lhs, previous_tag = entry
          tag = node.lhs_tag
          return lhs if !tag || previous_tag == tag

          previous = @instantiations[lhs.name]
          message = node.location.generate_error_message("Conflicting tag #{tag.s_value} for parameterized rule instance `#{node.expression}`")
          note = previous_tag ? "previous instantiation has tag #{previous_tag.s_value}" : "previous instantiation has no tag"
          raise ParseError.new("#{message}\n#{previous.location.generate_error_message(note)}")
        end

        def create_lhs(node : Node::RuleRhs::InstantiateRule, base : String)
          name = base
          suffix = 2
          while @reserved_names.includes?(name) || @instantiations.has_key?(name)
            name = "#{base}_#{suffix}"
            suffix += 1
          end
          tag = @declared_tags[name]?
          if tag && (explicit = node.lhs_tag) && explicit != tag
            message = node.location.generate_error_message("Conflicting tag #{explicit.s_value} for parameterized rule instance `#{node.expression}`")
            note = tag.location!.generate_error_message("`#{name}` declared with tag #{tag.s_value}")
            raise ParseError.new("#{message}\n#{note}")
          end

          lhs = Grammar::Symbol::Id.new(name: name, kind: :ident)
          tag ||= value_tag(node)
          @instantiations[name] = node
          @created_instances[node.expression] = {lhs, tag}
          @created_lhs_list << lhs
          {lhs, tag}
        end

        def redefined_rules
          @rules.select do |rule|
            @rules.count do |candidate|
              candidate.name == rule.name && candidate.required_parameters_count == rule.required_parameters_count
            end > 1
          end
        end

        private def select_rules(rules : Array(Rule), token : Node::RuleRhs::InstantiateRule)
          rules = reject_inline_rules(rules)
          rules = select_rules_by_name(rules, token.name)
          rules = rules.select { |rule| rule.required_parameters_count == token.args.size }
          raise "Invalid number of arguments. `#{token.name}`" if rules.empty?
          rules
        end

        private def reject_inline_rules(rules : Array(Rule))
          rules.reject(&.inline?)
        end

        private def select_rules_by_name(rules : Array(Rule), rule_name : String)
          rules = rules.select { |rule| rule.name == rule_name }
          raise "Parameterized rule does not exist. `#{rule_name}`" if rules.empty?
          rules
        end
      end
    end
  end
end
