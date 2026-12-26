require "../parse_error"
require "./ast"

module Lrama
  module Crg
    record LengthPrecedenceRelation, mode : Symbol, left : String, right : String, operator : String, location : Lrama::Lexer::Location

    class Lowerer
      RESERVED_BINDINGS = Set{"result", "values", "locations", "stack_base", "rule", "__span"}

      struct ValueSlot
        getter type : String
        getter slot : Int32

        def initialize(@type : String, @slot : Int32)
        end
      end

      struct SequenceResult
        getter rhs : Array(Grammar::Node::RuleRhs::Rhs)
        getter bindings : Array(Grammar::NativeBinding)
        getter values : Array(ValueSlot)
        getter location_slots : Hash(String, Int32)

        def initialize
          @rhs = [] of Grammar::Node::RuleRhs::Rhs
          @bindings = [] of Grammar::NativeBinding
          @values = [] of ValueSlot
          @location_slots = {} of String => Int32
        end
      end

      struct ElementResult
        getter node : Grammar::Node::RuleRhs::Symbol
        getter type : String
        getter? produces_value : Bool

        def initialize(@node : Grammar::Node::RuleRhs::Symbol, @type : String, @produces_value : Bool)
        end
      end

      private class LocationRewriteState
        property? uses_span : Bool = false
      end

      def initialize(
        @ast : GrammarDecl,
        @file : Lrama::Lexer::GrammarFile,
        @define : Hash(String?, String?),
        @force_locations : Bool,
      )
        @grammar = Grammar.new
        @default_location = Lrama::Lexer::Location.new(@file, 1, 0, 1, 0)
        @types = {} of String => String
        @token_types = {} of String => String
        @used_names = Set(String).new
        @declared_tokens = Set(String).new
        @keyword_flags = {} of String => Bool
        @literal_names = {} of String => String
        @literal_raw = {} of String => String
        @literal_order = [] of String
        @fragments = {} of String => String
        @token_nodes = [] of Grammar::Node::Base
        @type_nodes = [] of Grammar::Node::Base
        @precedence_nodes = [] of Grammar::Node::Base
        @inline_nodes = [] of Grammar::Node::Base
        @rule_nodes = [] of Grammar::Node::Base
        @param_hook_nodes = [] of Grammar::Node::Base
        @on_error_reduce_nodes = [] of Grammar::Node::Base
        @precedence_names = {} of String => String
        @rule_templates = {} of String => RuleDecl
        @instantiated_rules = {} of String => Tuple(String, String)
        @synthetic_counter = 0
      end

      def lower : Grammar
        setup_grammar
        collect_types
        register_literals_from_ast
        build_token_and_lexer
        build_precedence
        build_params_hooks_initial
        build_on_error_reduce
        build_rules

        @grammar.nodes.concat(@token_nodes)
        @grammar.nodes.concat(@precedence_nodes)
        @grammar.nodes.concat(@type_nodes)
        @grammar.nodes.concat(@param_hook_nodes)
        @grammar.nodes.concat(@on_error_reduce_nodes)
        @grammar.nodes.concat(@inline_nodes)
        @grammar.nodes.concat(@rule_nodes)
        @grammar.evaluate_nodes
        @grammar
      end

      private def setup_grammar
        @grammar.define = @define
        unless @grammar.define.has_key?("native.require")
          @grammar.define["native.require"] = "lrama/runtime"
        end
        @grammar.locations = @force_locations || @ast.locations?
        if expect = @ast.expect
          @grammar.expect = expect
        end
        if lr_type = @ast.lr_type
          case lr_type
          when "lalr", "ielr", "pslr"
            @grammar.define["lr.type"] = lr_type
          else
            error("unknown lr type: #{lr_type}", @default_location)
          end
        end
        if start = @ast.start_symbol
          start_loc = @ast.rules.first?.try(&.location) || @default_location
          @grammar.set_start_nterm(Lrama::Lexer::Token::Ident.new(start, start_loc))
        end
        apply_code_blocks
      end

      private def apply_code_blocks
        parts = @ast.requires.map do |path, _location|
          "require #{path.inspect}"
        end
        if prologue = @ast.prologue
          parts << prologue.code
        end
        unless parts.empty?
          @grammar.prologue = "\n#{parts.join("\n")}\n"
          @grammar.prologue_first_lineno = 1
        end
        if epilogue = @ast.epilogue
          @grammar.epilogue = "\n#{epilogue.code}\n"
          @grammar.epilogue_first_lineno = epilogue.location.first_line + 1
        end
      end

      private def collect_types
        seen_rules = Set(String).new
        @ast.rules.each do |rule|
          if seen_rules.includes?(rule.name)
            error("duplicate rule definition: #{rule.name}", rule.location)
          end
          seen_rules.add(rule.name)
          @used_names.add(rule.name)
          if rule.parameters.empty?
            @types[rule.name] = rule.return_type
          elsif rule.inline?
            error("parameterized inline rules are not supported yet", rule.location)
          else
            @rule_templates[rule.name] = rule
          end
        end
        @ast.tokens.each do |entry|
          case entry
          when TokenDecl
            type = entry.type_name || "String"
            @types[entry.name] = type
            @token_types[entry.name] = type
            @declared_tokens.add(entry.name)
            @used_names.add(entry.name)
            @precedence_names[entry.name] = entry.name
          when KeywordDecl
            entry.names.each do |name|
              @types[name] = "String" unless @types.has_key?(name)
              @token_types[name] = @types[name]
              @keyword_flags[name] = entry.case_insensitive?
              @used_names.add(name)
            end
          when SkipDecl, FragmentDecl, StateDecl
          end
        end
        @types["error"] = "Lrama::Runtime::Value"
      end

      private def register_literals_from_ast
        @ast.rules.each do |rule|
          rule.alternatives.each do |alt|
            collect_literals(alt.elements)
          end
        end
        @ast.precedences.each do |group|
          group.items.each do |item|
            if item.literal?
              register_literal(item.text, item.raw, item.location)
            end
          end
        end
      end

      private def collect_literals(elements : Array(Element))
        elements.each do |element|
          case element
          when LiteralRef
            register_literal(element.text, element.raw, element.location)
          when BoundElement
            collect_literals([element.element])
          when GroupElement
            collect_literals(element.elements)
          when QuantifiedElement
            collect_literals([element.element])
          when CallElement
            collect_literals(element.args)
          when SymbolRef
          end
        end
      end

      private def register_literal(text : String, raw : String) : String
        register_literal(text, raw, @default_location)
      end

      private def register_literal(text : String, raw : String, location : Lrama::Lexer::Location) : String
        if existing = @literal_names[text]?
          return existing
        end
        hex = text.bytes.map(&.to_s(16).upcase.rjust(2, '0')).join
        name = unique_name("CrgLit#{hex}")
        @literal_names[text] = name
        @literal_raw[text] = raw
        @literal_order << text
        @types[name] = "String"
        @token_types[name] = "String"
        @declared_tokens.add(name)
        add_token_node(name, "String", raw, location)
        name
      end

      # ameba:disable Metrics/CyclomaticComplexity
      private def build_token_and_lexer
        patterns = [] of LexerSpec::TokenPattern
        @literal_order.each do |text|
          name = @literal_names[text]
          raw = @literal_raw[text]
          line = @default_location.first_line
          pattern = literal_pattern(text)
          patterns << LexerSpec::TokenPattern.new(
            name, :token, raw, pattern, LexerSpec::ValueKind::String, false, ["INITIAL"], line,
            literal: text, value_type: "String", priority: patterns.size
          )
        end

        keyword_entries = [] of Tuple(String, Bool, Lrama::Lexer::Location)
        @ast.tokens.each do |entry|
          next unless entry.is_a?(KeywordDecl)
          entry.names.each do |name|
            keyword_entries << {name, entry.case_insensitive?, entry.location}
          end
        end
        keyword_entries.each do |name, case_insensitive, location|
          type = @types[name]?
          if type && type != "String"
            error("keyword token #{name} must be String", location)
          end
          unless @declared_tokens.includes?(name)
            @types[name] = "String"
            @declared_tokens.add(name)
            add_token_node(name, "String", nil, location)
          end
          source = keyword_pattern_source(name, case_insensitive)
          pattern = parse_regex_pattern(source, location)
          patterns << LexerSpec::TokenPattern.new(
            name, :token, source, pattern, LexerSpec::ValueKind::String, false, ["INITIAL"], location.first_line,
            value_type: "String", priority: patterns.size
          )
        end

        states = ["INITIAL"]
        @ast.tokens.each do |entry|
          if entry.is_a?(StateDecl)
            error("duplicate lexer state: #{entry.name}", entry.location) if states.includes?(entry.name)
            states << entry.name
          end
        end
        fragments = {} of String => String
        @ast.tokens.each do |entry|
          state_override = entry.is_a?(TokenDecl) || entry.is_a?(SkipDecl) ? entry.states : ["INITIAL"]
          state_override.each do |state_name|
            error("unknown lexer state: #{state_name}", entry.location) unless states.includes?(state_name)
          end
          case entry
          when FragmentDecl
            unless entry.pattern.kind == :regex
              error("fragment #{entry.name} must use a regex pattern", entry.location)
            end
            source = resolve_fragments(entry.pattern.text, fragments, entry.location)
            fragments[entry.name] = source
          when TokenDecl
            type = entry.type_name || "String"
            add_token_node(entry.name, type, nil, entry.location)
            pattern = entry.pattern
            resolved_text = pattern.literal? ? nil : resolve_fragments(pattern.text, fragments, pattern.location)
            source = pattern.literal? ? pattern.raw : (resolved_text || pattern.text)
            ast = pattern.literal? ? literal_pattern(pattern.text) : parse_regex_pattern(resolved_text || pattern.text, pattern.location)
            kind = lexer_value_kind(type, entry.converter, entry.location)
            pattern_kind = entry.name.starts_with?("YYLAYOUT") ? :layout : :token
            patterns << LexerSpec::TokenPattern.new(
              entry.name,
              pattern_kind,
              source,
              ast,
              kind,
              false,
              state_override,
              pattern.location.first_line,
              literal: pattern.literal? ? pattern.text : nil,
              value_type: type,
              converter_param: entry.converter.try(&.param),
              converter_code: entry.converter.try(&.code),
              priority: patterns.size,
            )
          when SkipDecl
            pattern = entry.pattern
            resolved_text = pattern.literal? ? nil : resolve_fragments(pattern.text, fragments, pattern.location)
            source = pattern.literal? ? pattern.raw : (resolved_text || pattern.text)
            ast = pattern.literal? ? literal_pattern(pattern.text) : parse_regex_pattern(resolved_text || pattern.text, pattern.location)
            patterns << LexerSpec::TokenPattern.new(
              nil,
              entry.layout? ? :layout : :skip,
              source,
              ast,
              LexerSpec::ValueKind::None,
              false,
              state_override,
              pattern.location.first_line,
              literal: pattern.literal? ? pattern.text : nil,
              priority: patterns.size,
            )
          when KeywordDecl, StateDecl, ErrorTokenDecl
          end
        end

        rules = patterns.map { |pattern| LexerSpec::Rule.new(pattern) }
        symbol_sets = build_symbol_sets(patterns)
        precedences, ties, no_ties = build_lexical_relations(patterns, symbol_sets)
        unless rules.empty?
          @grammar.lexer_spec = LexerSpec.new(
            rules, [] of String, false, states,
            token_patterns: patterns,
            lexical_precedences: precedences,
            lexical_ties: ties,
            lexical_no_ties: no_ties,
            symbol_sets: symbol_sets,
          )
        end
      end

      private def build_symbol_sets(patterns : Array(LexerSpec::TokenPattern)) : Hash(String, Array(String))
        known = Set(String).new
        patterns.each do |pattern|
          if name = pattern.name
            known.add(name)
          end
        end
        symbol_sets = {} of String => Array(String)
        @ast.symbol_sets.each do |decl|
          if symbol_sets.has_key?(decl.name)
            error("duplicate symbol set: #{decl.name}", decl.location)
          end
          if decl.name == "yyall" || known.includes?(decl.name)
            error("symbol set name conflicts with token: #{decl.name}", decl.location)
          end
          members = [] of String
          decl.names.each do |name|
            unless known.includes?(name)
              error("unknown token in symbol set #{decl.name}: #{name}", decl.location)
            end
            members << name unless members.includes?(name)
          end
          symbol_sets[decl.name] = members
        end
        symbol_sets
      end

      # ameba:disable Metrics/CyclomaticComplexity
      private def build_lexical_relations(
        patterns : Array(LexerSpec::TokenPattern),
        symbol_sets : Hash(String, Array(String)),
      )
        ordered_terminals = [] of String
        patterns.each do |pattern|
          if name = pattern.name
            ordered_terminals << name unless ordered_terminals.includes?(name)
          end
        end
        known_terminals = Set(String).new
        ordered_terminals.each { |name| known_terminals.add(name) }

        precedences = [] of LexerSpec::LexicalPrecedence
        length_relations = {} of Tuple(String, String) => LengthPrecedenceRelation

        @ast.lex_precs.each do |decl|
          operator = lexical_precedence_operator(decl.operator, decl.location)
          if decl.left == decl.right && !self_length_precedence?(operator)
            error("lexical precedence cannot relate token #{decl.left} to itself", decl.location)
          end
          lefts = resolve_lex_operand(decl.left, "lex_prec", decl.location, known_terminals, ordered_terminals, symbol_sets)
          rights = resolve_lex_operand(decl.right, "lex_prec", decl.location, known_terminals, ordered_terminals, symbol_sets)
          lefts.each do |left|
            rights.each do |right|
              if left == right
                next unless self_length_precedence?(operator)
              end
              precedences << LexerSpec::LexicalPrecedence.new(
                left, right, decl.operator, operator[:identity], operator[:length_mode], decl.location.first_line
              )
              mode = operator[:length_mode]
              next unless mode
              key = left < right ? {left, right} : {right, left}
              relation = LengthPrecedenceRelation.new(mode, left, right, decl.operator, decl.location)
              if existing = length_relations[key]?
                if existing.mode != mode || (mode == :right && (existing.left != left || existing.right != right))
                  error(
                    "contradictory lexical length precedence for #{key[0]} and #{key[1]}: " \
                    "#{existing.left} #{existing.operator} #{existing.right} at line #{existing.location.first_line} vs " \
                    "#{left} #{decl.operator} #{right} at line #{decl.location.first_line} (#{existing.mode} vs #{mode})",
                    decl.location,
                  )
                end
              else
                length_relations[key] = relation
              end
            end
          end
        end

        ties = [] of LexerSpec::LexicalTie
        @ast.lex_ties.each do |decl|
          resolve_lex_operand(decl.left, "lex_tie", decl.location, known_terminals, ordered_terminals, symbol_sets)
          resolve_lex_operand(decl.right, "lex_tie", decl.location, known_terminals, ordered_terminals, symbol_sets)
          ties << LexerSpec::LexicalTie.new(decl.left, decl.right, decl.location.first_line)
        end
        no_ties = [] of LexerSpec::LexicalNoTie
        @ast.lex_no_ties.each do |decl|
          resolve_lex_operand(decl.left, "lex_no_tie", decl.location, known_terminals, ordered_terminals, symbol_sets)
          resolve_lex_operand(decl.right, "lex_no_tie", decl.location, known_terminals, ordered_terminals, symbol_sets)
          no_ties << LexerSpec::LexicalNoTie.new(decl.left, decl.right, decl.location.first_line)
        end
        {precedences, ties, no_ties}
      end

      private def lexical_precedence_operator(
        operator : String,
        location : Lrama::Lexer::Location,
      ) : NamedTuple(identity: Bool, length_mode: Symbol?)
        case operator
        when "<~" then {identity: true, length_mode: :longest}
        when "<-" then {identity: true, length_mode: nil}
        when "-~" then {identity: false, length_mode: :longest}
        when "<<" then {identity: true, length_mode: :right}
        when "-<" then {identity: false, length_mode: :right}
        when "<s" then {identity: true, length_mode: :shortest}
        when "-s" then {identity: false, length_mode: :shortest}
        else
          error("unknown lexical precedence operator: #{operator}", location)
          {identity: false, length_mode: nil}
        end
      end

      private def self_length_precedence?(operator : NamedTuple(identity: Bool, length_mode: Symbol?)) : Bool
        !operator[:identity] && operator[:length_mode].in?({:longest, :shortest})
      end

      private def resolve_lex_operand(
        name : String,
        label : String,
        location : Lrama::Lexer::Location,
        known_terminals : Set(String),
        ordered_terminals : Array(String),
        symbol_sets : Hash(String, Array(String)),
      ) : Array(String)
        return ordered_terminals.dup if name == "yyall"
        if members = symbol_sets[name]?
          return members.dup
        end
        return [name] if known_terminals.includes?(name)
        error("unknown token in #{label}: #{name}", location)
        [] of String
      end

      private def add_token_node(name : String, type : String, alias_name : String?, location : Lrama::Lexer::Location)
        tag = Lrama::Lexer::Token::Tag.new("<#{type}>", location)
        token = Grammar::Node::Token.new(
          id: Lrama::Lexer::Token::Ident.new(name, location),
          alias_name: alias_name,
          tag: tag,
          location: location,
        )
        @token_nodes << Grammar::Node::TokenDecl.new(tokens: [token], location: location)
      end

      private def resolve_fragments(source : String, fragments : Hash(String, String), location : Lrama::Lexer::Location) : String
        result = source
        loop do
          match = result.match(/\{([A-Za-z_][A-Za-z0-9_]*)\}/)
          break unless match
          name = match[1]
          fragment = fragments[name]?
          error("unknown regex fragment: #{name}", location) unless fragment
          result = result.sub("{#{name}}") { "(#{fragment})" }
        end
        result
      end

      private def lexer_value_kind(type : String, converter : Converter?, location : Lrama::Lexer::Location) : LexerSpec::ValueKind
        return LexerSpec::ValueKind::None if converter
        case type
        when "String"                then LexerSpec::ValueKind::String
        when "Int32"                 then LexerSpec::ValueKind::Int
        when "Float64", "Float32"    then LexerSpec::ValueKind::Float
        when "Symbol"                then LexerSpec::ValueKind::Symbol
        when "Slice(UInt8)", "Bytes" then LexerSpec::ValueKind::Slice
        when "Nil"                   then LexerSpec::ValueKind::None
        else
          error("token type #{type} requires a converter block", location)
        end
      end

      private def literal_pattern(text : String) : LexerSpec::RegexAst
        parts = text.bytes.map { |byte| LexerSpec::Literal.new(byte).as(LexerSpec::RegexAst) }
        LexerSpec::Sequence.new(parts)
      end

      private def parse_regex_pattern(source : String, location : Lrama::Lexer::Location) : LexerSpec::RegexAst
        LexerSpec::RegexParser.new(source, location.first_line).parse
      rescue ex : LexerSpec::ParseError
        error(ex.message || "invalid regex", location)
      end

      private def keyword_pattern_source(name : String, case_insensitive : Bool) : String
        return name unless case_insensitive
        String.build do |io|
          name.each_char do |char|
            if char >= 'a' && char <= 'z'
              io << '[' << char << char.upcase << ']'
            elsif char >= 'A' && char <= 'Z'
              io << '[' << char.downcase << char << ']'
            else
              io << char
            end
          end
        end
      end

      private def build_precedence
        number = 0
        @ast.precedences.each do |group|
          loc = group.location
          if group.kind == :named
            level_name = group.name || raise "missing precedence name"
            token_name = unique_name("CrgPrec#{pascal_case(level_name)}")
            @precedence_names[level_name] = token_name
            @precedence_nodes << Grammar::Node::PrecedenceDecl.new(
              type: :precedence,
              tokens: [
                Grammar::Node::Token.new(
                  id: Lrama::Lexer::Token::Ident.new(token_name, loc),
                  location: loc,
                ),
              ],
              number: number,
              location: loc,
            )
          else
            tokens = group.items.map do |item|
              token_name = if item.literal?
                             @literal_names[item.text]? || register_literal(item.text, item.raw, item.location)
                           else
                             resolved = unique_existing_name(item.text)
                             @precedence_names[item.text] = resolved
                             resolved
                           end
              Grammar::Node::Token.new(
                id: Lrama::Lexer::Token::Ident.new(token_name, item.location),
                location: item.location,
              )
            end
            @precedence_nodes << Grammar::Node::PrecedenceDecl.new(
              type: group.kind,
              tokens: tokens,
              number: number,
              location: loc,
            )
          end
          number += 1
        end
      end

      # ameba:disable Metrics/CyclomaticComplexity
      private def build_params_hooks_initial
        @ast.params.each do |param|
          code = Lrama::Lexer::Token::UserCode.new(param.declaration, param.location)
          node = case param.kind
                 when :common then Grammar::Node::ParamDecl.new(params: [code], location: param.location)
                 when :parse  then Grammar::Node::ParseParamDecl.new(params: [code], location: param.location)
                 else              Grammar::Node::LexParamDecl.new(params: [code], location: param.location)
                 end
          @param_hook_nodes << node
        end
        @ast.hooks.each do |hook|
          ident = Lrama::Lexer::Token::Ident.new(hook.function, hook.location)
          node = case hook.kind
                 when :after_shift             then Grammar::Node::AfterShiftDecl.new(id: ident, location: hook.location)
                 when :before_reduce           then Grammar::Node::BeforeReduceDecl.new(id: ident, location: hook.location)
                 when :after_reduce            then Grammar::Node::AfterReduceDecl.new(id: ident, location: hook.location)
                 when :after_shift_error_token then Grammar::Node::AfterShiftErrorTokenDecl.new(id: ident, location: hook.location)
                 when :after_pop_stack         then Grammar::Node::AfterPopStackDecl.new(id: ident, location: hook.location)
                 else                               raise "unknown hook kind"
                 end
          @param_hook_nodes << node
        end
        if initial = @ast.initial_action
          code = Lrama::Lexer::Token::UserCode.new(initial.code, initial.location)
          @param_hook_nodes << Grammar::Node::InitialActionDecl.new(code: code, location: initial.location)
        end
        token_types = @token_types.values
        token_types.uniq!
        token_types.each do |type|
          if default_code = default_repair_value(type)
            tag = Lrama::Lexer::Token::Tag.new("<#{type}>", @default_location)
            code = Lrama::Lexer::Token::UserCode.new(" $$ = #{default_code}; ", @default_location)
            @param_hook_nodes << Grammar::Node::ErrorTokenDecl.new(
              ident_or_tags: [tag.as(Lrama::Lexer::Token::Base)],
              code: code,
              location: @default_location,
            )
          end
        end
        @ast.tokens.each do |entry|
          next unless entry.is_a?(ErrorTokenDecl)
          unless @declared_tokens.includes?(entry.name) || @keyword_flags.has_key?(entry.name)
            error("unknown token in error_token: #{entry.name}", entry.location)
          end
          code_text =
            if entry.action.fenced?
              " $$ = begin\n#{entry.action.code}\nend; "
            else
              " $$ = #{entry.action.code}; "
            end
          ident = Lrama::Lexer::Token::Ident.new(entry.name, entry.location)
          @param_hook_nodes << Grammar::Node::ErrorTokenDecl.new(
            ident_or_tags: [ident.as(Lrama::Lexer::Token::Base)],
            code: Lrama::Lexer::Token::UserCode.new(code_text, entry.action.location),
            location: entry.location,
          )
        end
      end

      private def default_repair_value(type : String) : String?
        case type
        when "Int32", "Int64", "UInt32", "UInt64", "UInt8", "UInt16", "Int8", "Int16"
          "0"
        when "Float32", "Float64"
          "0.0"
        when "Bool"
          "false"
        when "String"
          %("")
        when "Char"
          "' '"
        when "Symbol"
          ":empty"
        end
      end

      private def build_on_error_reduce
        @ast.on_error_reduces.each do |declaration|
          ids = declaration.names.map do |name|
            Lrama::Lexer::Token::Ident.new(name, declaration.location)
          end
          @on_error_reduce_nodes << Grammar::Node::OnErrorReduceDecl.new(
            ids: ids,
            location: declaration.location
          )
        end
      end

      private def build_rules
        seen_rules = Set(String).new
        @ast.rules.each do |rule|
          next unless rule.parameters.empty?
          if seen_rules.includes?(rule.name)
            error("duplicate rule definition: #{rule.name}", rule.location)
          end
          seen_rules.add(rule.name)
          if rule.inline?
            lower_inline_rule(rule)
          else
            add_type_node(rule.name, rule.return_type, rule.location)
            rule.alternatives.each do |alt|
              seq = lower_sequence(alt.elements, true, rule.location)
              native = build_native_action(alt, seq, alt.location)
              append_rule_node(rule.name, seq.rhs, native, alt.location, rule, alt.precedence_override)
            end
          end
        end
      end

      private def lower_inline_rule(rule : RuleDecl)
        rhs_list = [] of Array(Grammar::Node::Base)
        rule.alternatives.each do |alt|
          seq = lower_sequence(alt.elements, true, rule.location)
          native = build_native_action(alt, seq, alt.location)
          elements = [] of Grammar::Node::Base
          seq.rhs.each { |node| elements << node }
          if override = alt.precedence_override || rule.precedence_override
            token_name = @precedence_names[override]?
            error("unknown precedence level :#{override}", alt.location) unless token_name
            elements << Grammar::Node::RuleRhs::Prec.new(
              token: Lrama::Lexer::Token::Ident.new(token_name, alt.location),
              location: alt.location,
            )
          end
          elements << action_node(native, alt.location, true)
          rhs_list << elements
        end
        tag = Lrama::Lexer::Token::Tag.new("<#{rule.return_type}>", rule.location)
        @inline_nodes << Grammar::Node::ParameterizedRule.new(
          name: rule.name,
          parameters: [] of Lrama::Lexer::Token::Base,
          tag: tag,
          rhs_list: rhs_list,
          is_inline: true,
          location: rule.location,
        )
      end

      private def append_rule_node(
        name : String,
        rhs : Array(Grammar::Node::RuleRhs::Rhs),
        native : Grammar::NativeAction,
        location : Lrama::Lexer::Location,
        rule : RuleDecl,
        alt_precedence : String? = nil,
      )
        final_rhs = rhs.dup
        if override = alt_precedence || rule.precedence_override
          token_name = @precedence_names[override]?
          error("unknown precedence level :#{override}", location) unless token_name
          final_rhs << Grammar::Node::RuleRhs::Prec.new(
            token: Lrama::Lexer::Token::Ident.new(token_name, location),
            location: location,
          )
        end
        final_rhs << action_node(native, location, false)
        @rule_nodes << Grammar::Node::Rule.new(
          id: Lrama::Lexer::Token::Ident.new(name, location),
          rhs: final_rhs,
          location: location,
        )
      end

      private def action_node(native : Grammar::NativeAction, location : Lrama::Lexer::Location, expression : Bool) : Grammar::Node::RuleRhs::Action
        code = native_to_code(native, expression)
        Grammar::Node::RuleRhs::Action.new(
          code: Lrama::Lexer::Token::UserCode.new(code, location),
          location: location,
        )
      end

      private def native_to_code(native : Grammar::NativeAction, expression : Bool) : String
        lines = native.bindings.map do |binding|
          if binding.type == "Lrama::Runtime::Value"
            "#{binding.name} = $#{binding.slot}"
          else
            "#{binding.name} = ($#{binding.slot}).as(#{binding.type})"
          end
        end
        lines << native.code unless native.code.empty?
        body = lines.join("\n")
        body = body.lines.map { |line| line.strip.empty? ? "" : "  #{line}" }.join("\n")
        if expression
          "begin\n#{body}\nend"
        else
          "$$ = begin\n#{body}\nend"
        end
      end

      private def default_action(values : Array(ValueSlot)) : Tuple(Array(Grammar::NativeBinding), String)
        if values.empty?
          return {[] of Grammar::NativeBinding, "nil"}
        end
        if values.size == 1
          value = values.first
          name = "__value_0"
          return {[Grammar::NativeBinding.new(name, value.slot, value.type)], name}
        end
        bindings = [] of Grammar::NativeBinding
        names = [] of String
        values.each_with_index do |value, index|
          name = "__value_#{index}"
          bindings << Grammar::NativeBinding.new(name, value.slot, value.type)
          names << name
        end
        {bindings, "{#{names.join(", ")}}"}
      end

      private def lower_sequence(elements : Array(Element), allow_bindings : Bool, context : Lrama::Lexer::Location) : SequenceResult
        result = SequenceResult.new
        elements.each do |element|
          if element.is_a?(BoundElement)
            unless allow_bindings
              error("named bindings are only supported at the top level of an alternative", element.location)
            end
            name = element.name
            if RESERVED_BINDINGS.includes?(name)
              error("reserved binding name: #{name}", element.location)
            end
            if result.bindings.any? { |binding| binding.name == name }
              error("duplicate binding name: #{name}", element.location)
            end
            inner = lower_element(element.element, allow_bindings)
            slot = result.rhs.size + 1
            result.rhs << inner.node
            result.bindings << Grammar::NativeBinding.new(name, slot, inner.type)
            result.location_slots[name] = slot
            result.values << ValueSlot.new(inner.type, slot)
          else
            inner = lower_element(element, allow_bindings)
            slot = result.rhs.size + 1
            result.rhs << inner.node
            if !element.is_a?(LiteralRef) && inner.produces_value?
              result.values << ValueSlot.new(inner.type, slot)
            end
          end
        end
        result
      end

      private def lower_element(element : Element, allow_bindings : Bool) : ElementResult
        case element
        when BoundElement
          lowered = lower_element(element.element, allow_bindings)
          ElementResult.new(lowered.node, lowered.type, true)
        when SymbolRef
          if element.name.starts_with?("YYLAYOUT")
            error("layout token #{element.name} must not appear in a grammar rule", element.location)
          end
          token = Lrama::Lexer::Token::Ident.new(element.name, element.location)
          node = Grammar::Node::RuleRhs::Symbol.new(token: token, location: element.location)
          ElementResult.new(node, type_for(element.name, element.location), true)
        when LiteralRef
          name = @literal_names[element.text]? || register_literal(element.text, element.raw, element.location)
          token = Lrama::Lexer::Token::Ident.new(name, element.location)
          node = Grammar::Node::RuleRhs::Symbol.new(token: token, location: element.location)
          ElementResult.new(node, "String", false)
        when GroupElement
          create_group_helper(element.elements, element.location)
        when QuantifiedElement
          create_quantifier_helper(element, allow_bindings)
        when CallElement
          lower_call(element, allow_bindings)
        else
          error("unsupported grammar element", element.location)
        end
      end

      private def create_group_helper(elements : Array(Element), location : Lrama::Lexer::Location) : ElementResult
        seq = lower_sequence(elements, false, location)
        type = if seq.values.empty?
                 "Nil"
               elsif seq.values.size == 1
                 seq.values.first.type
               else
                 "Tuple(#{seq.values.map(&.type).join(", ")})"
               end
        bindings = [] of Grammar::NativeBinding
        code = if seq.values.empty?
                 "nil"
               elsif seq.values.size == 1
                 value = seq.values.first
                 bindings << Grammar::NativeBinding.new("__v0", value.slot, value.type)
                 "__v0"
               else
                 names = [] of String
                 seq.values.each_with_index do |value, index|
                   name = "__v#{index}"
                   bindings << Grammar::NativeBinding.new(name, value.slot, value.type)
                   names << name
                 end
                 "{#{names.join(", ")}}"
               end
        action = Grammar::NativeAction.new(code: code, bindings: bindings)
        helper_name = create_helper_rule(type, seq.rhs, [action], location)
        token = Lrama::Lexer::Token::Ident.new(helper_name, location)
        node = Grammar::Node::RuleRhs::Symbol.new(token: token, location: location)
        ElementResult.new(node, type, !seq.values.empty?)
      end

      private def create_quantifier_helper(element : QuantifiedElement, allow_bindings : Bool) : ElementResult
        inner = lower_element(element.element, allow_bindings)
        item_type = inner.type
        item_symbol = inner.node
        op = element.operator
        location = element.location
        helper_name = unique_name("crg_ebnf")
        helper_symbol = Grammar::Node::RuleRhs::Symbol.new(
          token: Lrama::Lexer::Token::Ident.new(helper_name, location),
          location: location,
        )

        case op
        when '?'
          helper_type = "#{item_type}?"
          empty_action = Grammar::NativeAction.new(code: "nil")
          value_binding = Grammar::NativeBinding.new("__v", 1, item_type)
          some_action = Grammar::NativeAction.new(code: "__v", bindings: [value_binding])
          create_helper_rules(helper_name, helper_type, [
            {[] of Grammar::Node::RuleRhs::Rhs, empty_action},
            {[item_symbol.as(Grammar::Node::RuleRhs::Rhs)], some_action},
          ], location)
          ElementResult.new(helper_symbol, helper_type, true)
        when '*'
          helper_type = "Array(#{item_type})"
          empty_action = Grammar::NativeAction.new(code: "Array(#{item_type}).new")
          list_binding = Grammar::NativeBinding.new("__list", 1, helper_type)
          item_binding = Grammar::NativeBinding.new("__item", 2, item_type)
          cons_action = Grammar::NativeAction.new(code: "__list << __item", bindings: [list_binding, item_binding])
          create_helper_rules(helper_name, helper_type, [
            {[] of Grammar::Node::RuleRhs::Rhs, empty_action},
            {[helper_symbol.as(Grammar::Node::RuleRhs::Rhs), item_symbol.as(Grammar::Node::RuleRhs::Rhs)], cons_action},
          ], location)
          ElementResult.new(helper_symbol, helper_type, true)
        when '+'
          helper_type = "Array(#{item_type})"
          item_binding = Grammar::NativeBinding.new("__item", 1, item_type)
          one_action = Grammar::NativeAction.new(code: "[__item]", bindings: [item_binding])
          list_binding = Grammar::NativeBinding.new("__list", 1, helper_type)
          next_binding = Grammar::NativeBinding.new("__item", 2, item_type)
          cons_action = Grammar::NativeAction.new(code: "__list << __item", bindings: [list_binding, next_binding])
          create_helper_rules(helper_name, helper_type, [
            {[item_symbol.as(Grammar::Node::RuleRhs::Rhs)], one_action},
            {[helper_symbol.as(Grammar::Node::RuleRhs::Rhs), item_symbol.as(Grammar::Node::RuleRhs::Rhs)], cons_action},
          ], location)
          ElementResult.new(helper_symbol, helper_type, true)
        else
          error("unsupported quantifier: #{op}", location)
        end
      end

      private def instantiate_parameterized(template : RuleDecl, call : CallElement) : ElementResult
        unless template.parameters.size == call.args.size
          error("rule #{template.name} expects #{template.parameters.size} arguments", call.location)
        end
        resolved_args = call.args.map { |arg| resolve_parameter_argument(arg) }
        arg_types = resolved_args.map { |arg| parameter_argument_type(arg, call.location) }
        substitutions = {} of String => Element
        template.parameters.each_with_index do |parameter, index|
          substitutions[parameter] = resolved_args[index]
        end
        type_bindings = {} of String => String
        template.parameters.each_with_index do |parameter, index|
          if type_annotation = template.parameter_types[parameter]?
            if template.type_parameters.includes?(type_annotation)
              type_bindings[type_annotation] = arg_types[index]
            end
          end
        end
        unbound = template.type_parameters.reject { |name| type_bindings.has_key?(name) }
        unless unbound.empty?
          error("cannot infer type parameter(s) #{unbound.join(", ")} for rule #{template.name}; annotate a parameter type", call.location)
        end
        substituted_type = substitute_type_parameters(template.return_type, type_bindings)
        signature = "#{template.name}(#{resolved_args.map { |arg| element_signature(arg) }.join(",")})"
        if existing = @instantiated_rules[signature]?
          helper_name, type = existing
          token = Lrama::Lexer::Token::Ident.new(helper_name, call.location)
          node = Grammar::Node::RuleRhs::Symbol.new(token: token, location: call.location)
          return ElementResult.new(node, type, true)
        end

        helper_name = unique_name("crg_inst_#{template.name}")
        type = substituted_type
        @instantiated_rules[signature] = {helper_name, type}
        add_type_node(helper_name, type, call.location)
        template.alternatives.each do |alt|
          substituted = alt.elements.map { |element| substitute_element(element, substitutions) }
          seq = lower_sequence(substituted, true, template.location)
          native = build_native_action(alt, seq, template.location)
          append_synthetic_rule(helper_name, seq.rhs, native, call.location, template)
        end
        token = Lrama::Lexer::Token::Ident.new(helper_name, call.location)
        node = Grammar::Node::RuleRhs::Symbol.new(token: token, location: call.location)
        ElementResult.new(node, type, true)
      end

      private def resolve_parameter_argument(element : Element) : Element
        case element
        when SymbolRef, LiteralRef
          element
        when BoundElement
          BoundElement.new(element.name, resolve_parameter_argument(element.element), element.location)
        else
          result = lower_element(element, false)
          token = result.node.token
          name = token.text_value
          @types[name] ||= result.type
          SymbolRef.new(name, element.location)
        end
      end

      private def parameter_argument_type(element : Element, location : Lrama::Lexer::Location) : String
        case element
        when SymbolRef
          type_for(element.name, location)
        when LiteralRef
          "String"
        when BoundElement
          parameter_argument_type(element.element, location)
        else
          error("could not determine type of rule argument", location)
        end
      end

      private def substitute_type_parameters(type : String, bindings : Hash(String, String)) : String
        result = type
        bindings.each do |name, replacement|
          result = result.gsub(/\b#{Regex.escape(name)}\b/, replacement)
        end
        result
      end

      private def substitute_element(element : Element, substitutions : Hash(String, Element)) : Element
        case element
        when SymbolRef
          substitutions[element.name]? || element
        when BoundElement
          BoundElement.new(element.name, substitute_element(element.element, substitutions), element.location)
        when GroupElement
          GroupElement.new(element.elements.map { |child| substitute_element(child, substitutions) }, element.location)
        when QuantifiedElement
          QuantifiedElement.new(substitute_element(element.element, substitutions), element.operator, element.location)
        when CallElement
          CallElement.new(element.name, element.args.map { |arg| substitute_element(arg, substitutions) }, element.location)
        else
          element
        end
      end

      private def element_signature(element : Element) : String
        case element
        when SymbolRef
          element.name
        when LiteralRef
          "lit(#{element.text.inspect})"
        when BoundElement
          "#{element.name}:#{element_signature(element.element)}"
        when GroupElement
          "(#{element.elements.map { |child| element_signature(child) }.join(",")})"
        when QuantifiedElement
          "#{element_signature(element.element)}#{element.operator}"
        when CallElement
          "#{element.name}(#{element.args.map { |arg| element_signature(arg) }.join(",")})"
        else
          "?"
        end
      end

      private def build_native_action(alt : Alternative, seq : SequenceResult, fallback_location : Lrama::Lexer::Location) : Grammar::NativeAction
        if action = alt.action
          rewritten, uses_span, location_bindings = rewrite_locations(action.code, seq.location_slots, @grammar.locations?, action.location)
          Grammar::NativeAction.new(
            code: rewritten,
            bindings: seq.bindings,
            location_bindings: location_bindings,
            uses_span: uses_span,
            fenced: action.fenced?,
            line: action.location.first_line,
          )
        else
          default_bindings, default_code = default_action(seq.values)
          Grammar::NativeAction.new(
            code: default_code,
            bindings: default_bindings,
            line: fallback_location.first_line,
          )
        end
      end

      private def append_synthetic_rule(
        name : String,
        rhs : Array(Grammar::Node::RuleRhs::Rhs),
        native : Grammar::NativeAction,
        location : Lrama::Lexer::Location,
        template : RuleDecl,
      )
        final_rhs = rhs.dup
        if override = template.precedence_override
          token_name = @precedence_names[override]?
          error("unknown precedence level :#{override}", location) unless token_name
          final_rhs << Grammar::Node::RuleRhs::Prec.new(
            token: Lrama::Lexer::Token::Ident.new(token_name, location),
            location: location,
          )
        end
        final_rhs << action_node(native, location, false)
        @rule_nodes << Grammar::Node::Rule.new(
          id: Lrama::Lexer::Token::Ident.new(name, location),
          rhs: final_rhs,
          location: location,
        )
      end

      private def lower_call(element : CallElement, allow_bindings : Bool) : ElementResult
        args = element.args
        if template = @rule_templates[element.name]?
          return instantiate_parameterized(template, element)
        end
        case element.name
        when "option"
          error("option expects 1 argument", element.location) unless args.size == 1
          create_quantifier_helper(QuantifiedElement.new(args[0], '?', element.location), allow_bindings)
        when "preceded", "terminated", "delimited"
          expected = element.name == "delimited" ? 3 : 2
          error("#{element.name} expects #{expected} arguments", element.location) unless args.size == expected
          lowered = args.map { |arg| lower_element(arg, allow_bindings) }
          item_index = element.name == "delimited" ? 1 : (element.name == "preceded" ? 1 : 0)
          item = lowered[item_index]
          bindings = [Grammar::NativeBinding.new("__item", item_index + 1, item.type)]
          action = Grammar::NativeAction.new(code: "__item", bindings: bindings)
          rhs = lowered.map(&.node.as(Grammar::Node::RuleRhs::Rhs))
          helper_name = create_helper_rule(item.type, rhs, [action], element.location)
          node = Grammar::Node::RuleRhs::Symbol.new(
            token: Lrama::Lexer::Token::Ident.new(helper_name, element.location),
            location: element.location,
          )
          ElementResult.new(node, item.type, true)
        when "separated_list", "separated_nonempty_list"
          error("#{element.name} expects 2 arguments", element.location) unless args.size == 2
          sep = lower_element(args[0], allow_bindings)
          item = lower_element(args[1], allow_bindings)
          item_type = item.type
          array_type = "Array(#{item_type})"
          nonempty_name = unique_name("crg_sep_nonempty")
          nonempty_symbol = Grammar::Node::RuleRhs::Symbol.new(
            token: Lrama::Lexer::Token::Ident.new(nonempty_name, element.location),
            location: element.location,
          )
          first_binding = Grammar::NativeBinding.new("__item", 1, item_type)
          first_action = Grammar::NativeAction.new(code: "[__item]", bindings: [first_binding])
          list_binding = Grammar::NativeBinding.new("__list", 1, array_type)
          next_binding = Grammar::NativeBinding.new("__item", 3, item_type)
          next_action = Grammar::NativeAction.new(code: "__list << __item", bindings: [list_binding, next_binding])
          create_helper_rules(nonempty_name, array_type, [
            {[item.node.as(Grammar::Node::RuleRhs::Rhs)], first_action},
            {
              [
                nonempty_symbol.as(Grammar::Node::RuleRhs::Rhs),
                sep.node.as(Grammar::Node::RuleRhs::Rhs),
                item.node.as(Grammar::Node::RuleRhs::Rhs),
              ],
              next_action,
            },
          ], element.location)
          if element.name == "separated_nonempty_list"
            return ElementResult.new(nonempty_symbol, array_type, true)
          end
          list_name = unique_name("crg_sep_list")
          list_symbol = Grammar::Node::RuleRhs::Symbol.new(
            token: Lrama::Lexer::Token::Ident.new(list_name, element.location),
            location: element.location,
          )
          empty_action = Grammar::NativeAction.new(code: "Array(#{item_type}).new")
          nonempty_binding = Grammar::NativeBinding.new("__list", 1, array_type)
          nonempty_action = Grammar::NativeAction.new(code: "__list", bindings: [nonempty_binding])
          create_helper_rules(list_name, array_type, [
            {[] of Grammar::Node::RuleRhs::Rhs, empty_action},
            {[nonempty_symbol.as(Grammar::Node::RuleRhs::Rhs)], nonempty_action},
          ], element.location)
          ElementResult.new(list_symbol, array_type, true)
        else
          error("unknown rule or combinator: #{element.name}", element.location)
        end
      end

      private def create_helper_rule(
        type : String,
        rhs : Array(Grammar::Node::RuleRhs::Rhs),
        actions : Array(Grammar::NativeAction),
        location : Lrama::Lexer::Location,
      ) : String
        action = actions.first
        helper_name = unique_name("crg_ebnf")
        create_helper_rules(helper_name, type, [{rhs, action}], location)
        helper_name
      end

      private def create_helper_rules(
        name : String,
        type : String,
        alternatives : Array(Tuple(Array(Grammar::Node::RuleRhs::Rhs), Grammar::NativeAction)),
        location : Lrama::Lexer::Location,
      )
        @types[name] = type
        add_type_node(name, type, location)
        alternatives.each do |rhs, action|
          final_rhs = rhs.dup
          final_rhs << action_node(action, location, false)
          @rule_nodes << Grammar::Node::Rule.new(
            id: Lrama::Lexer::Token::Ident.new(name, location),
            rhs: final_rhs,
            location: location,
          )
        end
      end

      private def add_type_node(name : String, type : String, location : Lrama::Lexer::Location)
        tag = Lrama::Lexer::Token::Tag.new("<#{type}>", location)
        symbol = Grammar::Node::Symbol.new(
          id: Lrama::Lexer::Token::Ident.new(name, location),
          tag: tag,
          location: location,
        )
        @type_nodes << Grammar::Node::TypeDecl.new(symbols: [symbol], location: location)
      end

      private def rewrite_locations(
        code : String,
        location_slots : Hash(String, Int32),
        locations_enabled : Bool,
        location : Lrama::Lexer::Location,
      ) : Tuple(String, Bool, Array(Grammar::NativeLocationBinding))
        output = String::Builder.new
        state = LocationRewriteState.new
        rewrite_location_chars(code.chars, 0, location_slots, locations_enabled, location, output, state, false)
        {output.to_s, state.uses_span?, [] of Grammar::NativeLocationBinding}
      end

      # ameba:disable Metrics/CyclomaticComplexity
      private def rewrite_location_chars(
        chars : Array(Char),
        index : Int32,
        location_slots : Hash(String, Int32),
        locations_enabled : Bool,
        location : Lrama::Lexer::Location,
        output : String::Builder,
        state : LocationRewriteState,
        stop_at_brace : Bool,
      ) : Int32
        depth = stop_at_brace ? 1 : 0
        while index < chars.size
          char = chars[index]
          if char == '<'
            if heredoc_end = copy_heredoc_chars(chars, index, output)
              index = heredoc_end
              next
            end
            output << char
            index += 1
          elsif char == '#'
            while index < chars.size
              current = chars[index]
              output << current
              index += 1
              break if current == '\n'
            end
          elsif char == '\''
            output << char
            index += 1
            while index < chars.size
              current = chars[index]
              output << current
              index += 1
              if current == '\\' && index < chars.size
                output << chars[index]
                index += 1
              elsif current == '\''
                break
              end
            end
          elsif char == '"'
            output << char
            index += 1
            while index < chars.size
              current = chars[index]
              if current == '\\'
                output << current
                index += 1
                if index < chars.size
                  output << chars[index]
                  index += 1
                end
              elsif current == '#' && index + 1 < chars.size && chars[index + 1] == '{'
                output << current
                output << chars[index + 1]
                index += 2
                index = rewrite_location_chars(chars, index, location_slots, locations_enabled, location, output, state, true)
              elsif current == '"'
                output << current
                index += 1
                break
              else
                output << current
                index += 1
              end
            end
          elsif char == '@'
            start = index + 1
            stop = start
            while stop < chars.size && (chars[stop].ascii_letter? || chars[stop].ascii_number? || chars[stop] == '_')
              stop += 1
            end
            name = chars[start...stop].join
            if name == "span"
              error("@span requires `locations`", location) unless locations_enabled
              state.uses_span = true
              output << "@$"
              index = stop
            elsif slot = location_slots[name]?
              error("@#{name} requires `locations`", location) unless locations_enabled
              output << "@#{slot}"
              index = stop
            elsif !name.empty?
              output << '@'
              index = start
            else
              output << '@'
              index += 1
            end
          elsif stop_at_brace && char == '{'
            depth += 1
            output << char
            index += 1
          elsif stop_at_brace && char == '}'
            depth -= 1
            output << char
            index += 1
            return index if depth == 0
          else
            output << char
            index += 1
          end
        end
        index
      end

      # ameba:disable Metrics/CyclomaticComplexity
      private def copy_heredoc_chars(chars : Array(Char), index : Int32, output : String::Builder) : Int32?
        return unless chars[index]? == '<' && chars[index + 1]? == '<'
        cursor = index + 2
        indented = false
        if chars[cursor]? == '-' || chars[cursor]? == '~'
          indented = true
          cursor += 1
        end
        quote = chars[cursor]?
        if quote != '\'' && quote != '"'
          quote = nil
        else
          cursor += 1
        end
        start = cursor
        while cursor < chars.size
          char = chars[cursor]
          break unless (char >= 'a' && char <= 'z') || (char >= 'A' && char <= 'Z') ||
                       char.ascii_number? || char == '_'
          cursor += 1
        end
        return if cursor == start
        delimiter = chars[start...cursor].join
        if quoted = quote
          return unless chars[cursor]? == quoted
          cursor += 1
        elsif !indented && !(delimiter[0] >= 'A' && delimiter[0] <= 'Z')
          return
        end
        while cursor < chars.size && chars[cursor] != '\n'
          cursor += 1
        end
        cursor += 1 if cursor < chars.size
        loop do
          return if cursor >= chars.size
          line_start = cursor
          while cursor < chars.size && chars[cursor] != '\n'
            cursor += 1
          end
          line = chars[line_start...cursor].join
          cursor += 1 if cursor < chars.size && chars[cursor] == '\n'
          if (indented ? line.strip : line) == delimiter
            chars[index...cursor].each { |value| output << value }
            return cursor
          end
        end
      end

      private def type_for(name : String, location : Lrama::Lexer::Location) : String
        @types[name]? || error("unknown symbol `#{name}`", location)
      end

      private def unique_name(prefix : String) : String
        name = prefix
        while @used_names.includes?(name)
          @synthetic_counter += 1
          name = "#{prefix}_#{@synthetic_counter}"
        end
        @used_names.add(name)
        name
      end

      private def unique_existing_name(name : String) : String
        return name if @used_names.includes?(name)
        @used_names.add(name)
        name
      end

      private def pascal_case(name : String) : String
        name.split(/[^A-Za-z0-9]+/).reject(&.empty?).map(&.capitalize).join
      end

      private def error(message : String, location : Lrama::Lexer::Location)
        raise ParseError.new(location.generate_error_message(message))
      end
    end
  end
end
