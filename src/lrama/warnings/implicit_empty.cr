module Lrama
  class Warnings
    class ImplicitEmpty
      def initialize(@logger : Logger, @warnings : Bool)
      end

      def warn(grammar : Grammar)
        return unless @warnings

        grammar.rule_builders.each do |builder|
          next if !builder.rhs.empty? || builder.explicit_empty?
          lhs = builder.lhs || raise "Missing empty rule LHS"
          location = builder.lhs_location || raise "Missing empty rule LHS location"
          @logger.warn(location.generate_error_message("empty rule for #{lhs.name} without %empty").chomp)
        end
      end
    end
  end
end
