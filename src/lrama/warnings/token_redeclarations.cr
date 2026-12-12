module Lrama
  class Warnings
    # Declaration history remains distinct from prepared symbol resolution.
    class TokenRedeclarations
      def initialize(@logger : Logger)
      end

      def warn(grammar : Grammar) : Nil
        declarations = {} of String => Grammar::Node::Token
        aliases = {} of String => String
        grammar.nodes.each do |node|
          next unless node.is_a?(Grammar::Node::TokenDecl)
          node.tokens.each do |token|
            name = token.id.s_value
            if previous = declarations[name]?
              @logger.warn(diagnostic(token.location, "symbol #{name} redeclared") + "\n" +
                           diagnostic(previous.location, "previous declaration"))
            else
              declarations[name] = token
            end
            warn_alias(token, aliases)
          end
        end
      end

      # Warning diagnostics retain the source location formatter's final newline.
      private def diagnostic(location : Lexer::Location, message : String) : String
        location.generate_error_message(message) + "\n"
      end

      private def warn_alias(token : Grammar::Node::Token, aliases : Hash(String, String)) : Nil
        alias_name = token.alias_name
        return unless alias_name
        name = token.id.s_value
        if previous_alias = aliases[name]?
          message = previous_alias == alias_name ? "symbol #{alias_name} used more than once as a literal string" : "symbol #{name} given more than one literal string"
          @logger.warn(diagnostic(token.location, message))
        else
          aliases[name] = alias_name
        end
      end
    end
  end
end
