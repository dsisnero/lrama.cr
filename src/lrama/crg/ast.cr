module Lrama
  module Crg
    alias Location = Lrama::Lexer::Location

    class Pattern
      getter kind : Symbol # :regex or :literal
      getter text : String
      getter raw : String
      getter location : Location

      def initialize(@kind : Symbol, @text : String, @raw : String, @location : Location)
      end

      def literal? : Bool
        kind == :literal
      end
    end

    class Converter
      getter param : String
      getter code : String
      getter location : Location

      def initialize(@param : String, @code : String, @location : Location)
      end
    end

    class TokenDecl
      getter name : String
      getter type_name : String?
      getter pattern : Pattern
      getter converter : Converter?
      getter states : Array(String)
      getter location : Location

      def initialize(
        @name : String,
        @type_name : String?,
        @pattern : Pattern,
        @converter : Converter?,
        @location : Location,
        @states : Array(String) = ["INITIAL"],
      )
      end
    end

    class SkipDecl
      getter pattern : Pattern
      getter? layout : Bool
      getter states : Array(String)
      getter location : Location

      def initialize(@pattern : Pattern, @layout : Bool, @location : Location, @states : Array(String) = ["INITIAL"])
      end
    end

    class StateDecl
      getter name : String
      getter location : Location

      def initialize(@name : String, @location : Location)
      end
    end

    class KeywordDecl
      getter names : Array(String)
      getter? case_insensitive : Bool
      getter location : Location

      def initialize(@names : Array(String), @case_insensitive : Bool, @location : Location)
      end
    end

    class FragmentDecl
      getter name : String
      getter pattern : Pattern
      getter location : Location

      def initialize(@name : String, @pattern : Pattern, @location : Location)
      end
    end

    class ErrorTokenDecl
      getter name : String
      getter action : Action
      getter location : Location

      def initialize(@name : String, @action : Action, @location : Location)
      end
    end

    alias TokenEntry = TokenDecl | SkipDecl | KeywordDecl | FragmentDecl | StateDecl | ErrorTokenDecl

    class SymbolSetDecl
      getter name : String
      getter names : Array(String)
      getter location : Location

      def initialize(@name : String, @names : Array(String), @location : Location)
      end
    end

    class LexPrecDecl
      getter left : String
      getter operator : String
      getter right : String
      getter location : Location

      def initialize(@left : String, @operator : String, @right : String, @location : Location)
      end
    end

    class LexTieDecl
      getter left : String
      getter right : String
      getter location : Location

      def initialize(@left : String, @right : String, @location : Location)
      end
    end

    class LexNoTieDecl
      getter left : String
      getter right : String
      getter location : Location

      def initialize(@left : String, @right : String, @location : Location)
      end
    end

    class PrecedenceItem
      getter? literal : Bool
      getter text : String
      getter raw : String
      getter location : Location

      def initialize(@literal : Bool, @text : String, @raw : String, @location : Location)
      end
    end

    class PrecedenceGroup
      getter kind : Symbol
      getter items : Array(PrecedenceItem)
      getter name : String?
      getter location : Location

      def initialize(
        @kind : Symbol,
        @items : Array(PrecedenceItem),
        @name : String?,
        @location : Location,
      )
      end
    end

    class ParamDecl
      getter kind : Symbol # :common, :parse, :lex
      getter name : String
      getter type_name : String
      getter location : Location

      def initialize(@kind : Symbol, @name : String, @type_name : String, @location : Location)
      end

      def declaration : String
        "#{name} : #{type_name}"
      end
    end

    class HookDecl
      getter kind : Symbol
      getter function : String
      getter location : Location

      def initialize(@kind : Symbol, @function : String, @location : Location)
      end
    end

    class OnErrorReduceDecl
      getter names : Array(String)
      getter location : Location

      def initialize(@names : Array(String), @location : Location)
      end
    end

    class CodeBlock
      getter code : String
      getter location : Location

      def initialize(@code : String, @location : Location)
      end
    end

    class Action
      getter code : String
      getter location : Location
      getter? fenced : Bool

      def initialize(@code : String, @location : Location, @fenced : Bool)
      end
    end

    abstract class Element
      getter location : Location

      def initialize(@location : Location)
      end
    end

    class SymbolRef < Element
      getter name : String

      def initialize(@name : String, location : Location)
        super(location)
      end
    end

    class LiteralRef < Element
      getter text : String
      getter raw : String

      def initialize(@text : String, @raw : String, location : Location)
        super(location)
      end
    end

    class GroupElement < Element
      getter elements : Array(Element)

      def initialize(@elements : Array(Element), location : Location)
        super(location)
      end
    end

    class QuantifiedElement < Element
      getter element : Element
      getter operator : Char

      def initialize(@element : Element, @operator : Char, location : Location)
        super(location)
      end
    end

    class CallElement < Element
      getter name : String
      getter args : Array(Element)

      def initialize(@name : String, @args : Array(Element), location : Location)
        super(location)
      end
    end

    class BoundElement < Element
      getter name : String
      getter element : Element

      def initialize(@name : String, @element : Element, location : Location)
        super(location)
      end
    end

    class Alternative
      getter elements : Array(Element)
      getter action : Action?
      getter location : Location
      getter precedence_override : String?

      def initialize(@elements : Array(Element), @action : Action?, @location : Location, @precedence_override : String? = nil)
      end
    end

    class RuleDecl
      getter name : String
      getter type_parameters : Array(String)
      getter parameters : Array(String)
      getter parameter_types : Hash(String, String)
      getter return_type : String
      getter alternatives : Array(Alternative)
      getter? inline : Bool
      getter? public : Bool
      getter precedence_override : String?
      getter location : Location

      def initialize(
        @name : String,
        @type_parameters : Array(String),
        @parameters : Array(String),
        @parameter_types : Hash(String, String),
        @return_type : String,
        @alternatives : Array(Alternative),
        @inline : Bool,
        @public : Bool,
        @precedence_override : String?,
        @location : Location,
      )
      end
    end

    class GrammarDecl
      property name : String
      property requires : Array(Tuple(String, Location))
      property prologue : CodeBlock?
      property epilogue : CodeBlock?
      property initial_action : Action?
      property start_symbol : String?
      property? locations : Bool
      property lr_type : String?
      property expect : Int32?
      property tokens : Array(TokenEntry)
      property symbol_sets : Array(SymbolSetDecl)
      property lex_precs : Array(LexPrecDecl)
      property lex_ties : Array(LexTieDecl)
      property lex_no_ties : Array(LexNoTieDecl)
      property precedences : Array(PrecedenceGroup)
      property params : Array(ParamDecl)
      property hooks : Array(HookDecl)
      property on_error_reduces : Array(OnErrorReduceDecl)
      property rules : Array(RuleDecl)

      def initialize(@name : String = "Grammar")
        @requires = [] of Tuple(String, Location)
        @prologue = nil
        @epilogue = nil
        @initial_action = nil
        @start_symbol = nil
        @locations = false

        @lr_type = nil
        @expect = nil
        @tokens = [] of TokenEntry
        @symbol_sets = [] of SymbolSetDecl
        @lex_precs = [] of LexPrecDecl
        @lex_ties = [] of LexTieDecl
        @lex_no_ties = [] of LexNoTieDecl
        @precedences = [] of PrecedenceGroup
        @params = [] of ParamDecl
        @hooks = [] of HookDecl
        @on_error_reduces = [] of OnErrorReduceDecl
        @rules = [] of RuleDecl
      end
    end
  end
end
