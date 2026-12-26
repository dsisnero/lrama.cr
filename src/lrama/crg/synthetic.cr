module Lrama
  module Crg
    # Identifies synthetic EBNF/instantiation helper rules and symbols.
    module Synthetic
      PREFIXES = {"crg_ebnf", "crg_sep_", "crg_inst_"}

      def self.name?(name : String?) : Bool
        return false unless name
        PREFIXES.any? { |prefix| name.starts_with?(prefix) }
      end

      def self.symbol?(symbol : Grammar::Symbol) : Bool
        name?(symbol.name)
      end

      def self.rule?(rule : Grammar::Rule) : Bool
        lhs = rule.lhs
        name?(lhs ? lhs.name : rule._lhs.try(&.name))
      end

      def self.display_name(symbol : Grammar::Symbol) : String
        symbol?(symbol) ? "…" : symbol.display_name
      end

      def self.rule_name(rule : Grammar::Rule) : String
        rule?(rule) ? "…" : rule.display_name
      end
    end
  end
end
