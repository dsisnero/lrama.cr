require "../diagram/projection"

module Lrama
  class Grammar
    class Rule
      property id : Int32?
      property _lhs : Symbol::Id?
      property _lhs_location : Lexer::Location?
      property _rhs_locations : Array(Lexer::Location?)?
      property lhs : Grammar::Symbol?
      property lhs_tag : Lexer::Token::Tag?
      property _rhs : Array(Symbol::Id)?
      property rhs : Array(Grammar::Symbol)?
      property token_code : Lexer::Token::UserCode?
      property native_action : Grammar::NativeAction?
      property position_in_original_rule_rhs : Int32?
      property nullable : Bool?
      property precedence_sym : Grammar::Symbol?
      property lineno : Int32?
      property original_rule : Rule?

      def initialize(
        @id : Int32? = nil,
        @_lhs : Symbol::Id? = nil,
        @lhs : Grammar::Symbol? = nil,
        @lhs_tag : Lexer::Token::Tag? = nil,
        @_rhs : Array(Symbol::Id)? = nil,
        @rhs : Array(Grammar::Symbol)? = nil,
        @token_code : Lexer::Token::UserCode? = nil,
        @native_action : Grammar::NativeAction? = nil,
        @position_in_original_rule_rhs : Int32? = nil,
        @nullable : Bool? = nil,
        @precedence_sym : Grammar::Symbol? = nil,
        @lineno : Int32? = nil,
        @_lhs_location : Lexer::Location? = nil,
        @_rhs_locations : Array(Lexer::Location?)? = nil,
      )
        @original_rule = nil
      end

      # Require raw lowering metadata, retaining the stored array's identity.
      def _rhs! : Array(Symbol::Id)
        _rhs || raise "Rule raw RHS is missing"
      end

      # Require resolved symbols without treating missing metadata as an empty rule.
      def rhs! : Array(Grammar::Symbol)
        rhs || raise "Rule RHS is not resolved"
      end

      def ==(other : Rule) : Bool
        self.class == other.class && lhs == other.lhs && lhs_tag == other.lhs_tag &&
          rhs == other.rhs && token_code == other.token_code &&
          native_action.try(&.code) == other.native_action.try(&.code) &&
          position_in_original_rule_rhs == other.position_in_original_rule_rhs &&
          nullable == other.nullable && precedence_sym == other.precedence_sym && lineno == other.lineno
      end

      def hash(hasher)
        tag = lhs_tag
        code = token_code
        # Token equality uses runtime class and text; ignore raw lowering metadata.
        {self.class, lhs, tag.try(&.class), tag.try(&.s_value), rhs,
         code.try(&.class), code.try(&.s_value), native_action.try(&.code), position_in_original_rule_rhs,
         nullable, precedence_sym, lineno}.hash(hasher)
      end

      def display_name
        lhs_name = lhs.try(&.name) || _lhs.try(&.name) || ""
        rhs_names =
          if empty_rule?
            "ε"
          else
            rhs!.map(&.name).join(" ")
          end
        "#{lhs_name} -> #{rhs_names}"
      end

      def display_name_without_action
        lhs_name = lhs.try(&.name) || _lhs.try(&.name) || ""
        rhs_names =
          if empty_rule?
            "ε"
          else
            rhs!.compact_map { |sym| sym.first_set.empty? ? nil : sym.name }.join(" ")
          end
        "#{lhs_name} -> #{rhs_names}"
      end

      def to_diagrams : Lrama::Diagram::Railroad::Skip | Lrama::Diagram::Railroad::Sequence
        symbols = rhs!
        return Lrama::Diagram::Railroad::Skip.new if symbols.empty?
        items = symbols.map do |symbol|
          if symbol.term?
            Lrama::Diagram::Railroad::Terminal.new(symbol.name)
          else
            Lrama::Diagram::Railroad::NonTerminal.new(symbol.name)
          end.as(Lrama::Diagram::Railroad::Node)
        end
        Lrama::Diagram::Railroad::Sequence.new(items)
      end

      def as_comment
        lhs_name = lhs.try(&.name) || _lhs.try(&.name) || ""
        rhs_names =
          if empty_rule?
            "%empty"
          else
            rhs!.map(&.display_name).join(" ")
          end
        "#{lhs_name}: #{rhs_names}"
      end

      def with_actions
        "#{display_name} {#{token_code.try(&.s_value)}}"
      end

      def empty_rule?
        rhs!.empty?
      end

      def precedence
        precedence_sym.try(&.precedence)
      end

      def initial_rule?
        id == 0
      end

      def contains_at_reference?
        token_code.try(&.references.any? { |ref| ref.type == :at }) || false
      end

      def translated_code(grammar : Grammar) : String?
        code = token_code
        return unless code
        Code::RuleAction.new(:rule_action, code, self, grammar).translated_code
      end
    end
  end
end
