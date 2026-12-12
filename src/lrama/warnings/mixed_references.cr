module Lrama
  class Warnings
    class MixedReferences
      private class Usage
        property? positional = false
        property? named = false
      end

      def initialize(@logger : Logger, @warnings : Bool)
      end

      def warn(grammar : Grammar) : Nil
        return unless @warnings

        build_grouped_usage(grammar).each_value do |rule, usage|
          next unless usage.positional? && usage.named?
          @logger.warn("rule `#{rule.as_comment}` mixes positional and named references; use named references consistently")
        end
      end

      private def build_grouped_usage(grammar : Grammar)
        # Ruby Rule Hash keys use identity even though Rule#== compares values.
        grouped = {} of UInt64 => Tuple(Grammar::Rule, Usage)
        grammar.rules.each do |rule|
          next unless code = rule.token_code
          original = rule.original_rule || rule
          _, usage = grouped[original.object_id] ||= {original, Usage.new}
          classify_references(code.references, code.s_value, usage)
        end
        grouped
      end

      private def classify_references(references : Array(Grammar::Reference), source : String, usage : Usage) : Nil
        references.each do |ref|
          if positional_reference?(ref)
            usage.positional = true
          elsif named_reference?(ref, source)
            usage.named = true
          end
        end
      end

      private def positional_reference?(ref : Grammar::Reference) : Bool
        reference_type_supported?(ref) && !ref.index.nil? && ref.name.nil?
      end

      private def named_reference?(ref : Grammar::Reference, source : String) : Bool
        return false unless reference_type_supported?(ref)
        return true if ref.name && ref.name != "$"
        lhs_alias_reference?(ref, source)
      end

      private def reference_type_supported?(ref : Grammar::Reference) : Bool
        ref.type == :dollar || ref.type == :at || ref.type == :index
      end

      private def lhs_alias_reference?(ref : Grammar::Reference, source : String) : Bool
        return false unless ref.name == "$"
        lexeme = source[ref.first_column...ref.last_column]?
        return false unless lexeme
        !special_lhs_reference_lexeme?(lexeme)
      end

      private def special_lhs_reference_lexeme?(lexeme : String) : Bool
        lexeme == "$$" || lexeme == "@$" || lexeme == "$:$" || (lexeme.starts_with?("$<") && lexeme.ends_with?("$"))
      end
    end
  end
end
