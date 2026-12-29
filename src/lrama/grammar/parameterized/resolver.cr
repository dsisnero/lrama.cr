module Lrama
  class Grammar
    module Parameterized
      class Resolver
        MAX_INSTANCE_SIZE = 200

        property rules : Array(Rule)
        property created_lhs_list : Array(Grammar::Symbol::Id)
        getter inline_counter = Counter.new(1)
        property? union_defined : Bool = false
        property? logical_locations : Bool = false
        getter inline_stack_builders = {} of Inline::StackAction => Grammar::RuleBuilder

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
          @rules.reverse.find { |rule| rule.name == token.name && rule.inline? }
        end

        def created_lhs(lhs_s_value : String)
          @created_lhs_list.reverse.find { |created_lhs| created_lhs.name == lhs_s_value }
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
