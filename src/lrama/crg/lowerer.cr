require "../parse_error"
require "./ast"

module Lrama
  module Crg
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
        @token_nodes = [] of Grammar::Node::Base
        @type_nodes = [] of Grammar::Node::Base
        @precedence_nodes = [] of Grammar::Node::Base
        @rule_nodes = [] of Grammar::Node::Base
        @param_hook_nodes = [] of Grammar::Node::Base
        @precedence_names = {} of String => String
        @synthetic_counter = 0
      end

      def lower : Grammar
        setup_grammar
        collect_types
        register_literals_from_ast
        build_token_and_lexer
        build_precedence
        build_params_hooks_initial
        build_rules

        @grammar.nodes.concat(@token_nodes)
        @grammar.nodes.concat(@precedence_nodes)
        @grammar.nodes.concat(@type_nodes)
        @grammar.nodes.concat(@param_hook_nodes)
        @grammar.nodes.concat(@rule_nodes)
        @grammar.evaluate_nodes
        @grammar
      end

      private def setup_grammar
        @grammar.define = @define
        @grammar.locations = @force_locations || @ast.locations?
        if expect = @ast.expect
          @grammar.expect = expect
        end
        if lr_type = @ast.lr_type
          case lr_type
          when "lalr", "ielr"
            @grammar.define["lr.type"] = lr_type
          when "pslr"
            error("lr :pslr is not implemented yet", @default_location)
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
        @ast.rules.each do |rule|
          unless rule.parameters.empty?
            error("parameterized rules are not supported in .crg yet", rule.location)
          end
          if @types.has_key?(rule.name) && @ast.rules.count { |candidate| candidate.name == rule.name } > 1
            error("duplicate rule definition: #{rule.name}", rule.location)
          end
          @types[rule.name] = rule.return_type
          @used_names.add(rule.name)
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
          when SkipDecl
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
        rules = [] of LexerSpec::Rule
        @literal_order.each do |text|
          name = @literal_names[text]
          raw = @literal_raw[text]
          line = @default_location.first_line
          pattern = literal_pattern(text)
          rules << LexerSpec::Rule.new(
            :token, name, raw, pattern, LexerSpec::ValueKind::String, false, ["INITIAL"], line, literal: true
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
          rules << LexerSpec::Rule.new(
            :token, name, source, pattern, LexerSpec::ValueKind::String, false, ["INITIAL"], location.first_line, literal: false
          )
        end

        @ast.tokens.each do |entry|
          case entry
          when TokenDecl
            type = entry.type_name || "String"
            add_token_node(entry.name, type, nil, entry.location)
            pattern = entry.pattern
            source = pattern.literal? ? pattern.raw : pattern.text
            ast = pattern.literal? ? literal_pattern(pattern.text) : parse_regex_pattern(pattern.text, pattern.location)
            kind = lexer_value_kind(type, entry.converter, entry.location)
            rules << LexerSpec::Rule.new(
              :token,
              entry.name,
              source,
              ast,
              kind,
              false,
              ["INITIAL"],
              pattern.location.first_line,
              literal: pattern.literal?,
              converter_param: entry.converter.try(&.param),
              converter_code: entry.converter.try(&.code),
            )
          when SkipDecl
            pattern = entry.pattern
            source = pattern.literal? ? pattern.raw : pattern.text
            ast = pattern.literal? ? literal_pattern(pattern.text) : parse_regex_pattern(pattern.text, pattern.location)
            rules << LexerSpec::Rule.new(
              :skip,
              nil,
              source,
              ast,
              LexerSpec::ValueKind::None,
              false,
              ["INITIAL"],
              pattern.location.first_line,
              literal: pattern.literal?,
            )
          when KeywordDecl
          end
        end

        @grammar.lexer_spec = LexerSpec.new(rules, [] of String, false, ["INITIAL"]) unless rules.empty?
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

      private def build_rules
        seen_rules = Set(String).new
        @ast.rules.each do |rule|
          if seen_rules.includes?(rule.name)
            error("duplicate rule definition: #{rule.name}", rule.location)
          end
          seen_rules.add(rule.name)
          add_type_node(rule.name, rule.return_type, rule.location)
          rule.alternatives.each do |alt|
            seq = lower_sequence(alt.elements, true, rule.location)
            if action = alt.action
              rewritten, uses_span, location_bindings = rewrite_locations(action.code, seq.location_slots, @grammar.locations?, action.location)
              native = Grammar::NativeAction.new(
                code: rewritten,
                bindings: seq.bindings,
                location_bindings: location_bindings,
                uses_span: uses_span,
                fenced: action.fenced?,
                line: action.location.first_line,
              )
            else
              default_bindings, default_code = default_action(seq.values)
              native = Grammar::NativeAction.new(
                code: default_code,
                bindings: default_bindings,
                line: alt.location.first_line,
              )
            end
            append_rule_node(rule.name, seq.rhs, native, alt.location, rule)
          end
        end
      end

      private def append_rule_node(
        name : String,
        rhs : Array(Grammar::Node::RuleRhs::Rhs),
        native : Grammar::NativeAction,
        location : Lrama::Lexer::Location,
        rule : RuleDecl,
      )
        final_rhs = rhs.dup
        if override = rule.precedence_override
          token_name = @precedence_names[override]?
          error("unknown precedence level :#{override}", location) unless token_name
          final_rhs << Grammar::Node::RuleRhs::Prec.new(
            token: Lrama::Lexer::Token::Ident.new(token_name, location),
            location: location,
          )
        end
        if final_rhs.empty?
          final_rhs << Grammar::Node::RuleRhs::Empty.new(location: location)
        end
        @rule_nodes << Grammar::Node::Rule.new(
          id: Lrama::Lexer::Token::Ident.new(name, location),
          rhs: final_rhs,
          native_action: native,
          location: location,
        )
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

      private def lower_call(element : CallElement, allow_bindings : Bool) : ElementResult
        args = element.args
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
        add_type_node(name, type, location)
        alternatives.each do |rhs, action|
          final_rhs = rhs.dup
          if final_rhs.empty?
            final_rhs << Grammar::Node::RuleRhs::Empty.new(location: location)
          end
          @rule_nodes << Grammar::Node::Rule.new(
            id: Lrama::Lexer::Token::Ident.new(name, location),
            rhs: final_rhs,
            native_action: action,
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

      # ameba:disable Metrics/CyclomaticComplexity
      private def rewrite_locations(
        code : String,
        location_slots : Hash(String, Int32),
        locations_enabled : Bool,
        location : Lrama::Lexer::Location,
      ) : Tuple(String, Bool, Array(Grammar::NativeLocationBinding))
        out = String::Builder.new
        chars = code.chars
        index = 0
        uses_span = false
        location_bindings = [] of Grammar::NativeLocationBinding
        used_names = Set(String).new
        while index < chars.size
          char = chars[index]
          if char == '#'
            while index < chars.size
              out << chars[index]
              break if chars[index] == '\n'
              index += 1
            end
            index += 1
            next
          elsif char == '"' || char == '\''
            quote = char
            out << char
            index += 1
            while index < chars.size
              current = chars[index]
              out << current
              index += 1
              if current == '\\'
                if index < chars.size
                  out << chars[index]
                  index += 1
                end
              elsif current == quote
                break
              end
            end
            next
          elsif char == '@'
            start = index + 1
            stop = start
            while stop < chars.size && (chars[stop].ascii_letter? || chars[stop].ascii_number? || chars[stop] == '_')
              stop += 1
            end
            name = chars[start...stop].join
            if name == "span"
              error("@span requires `locations`", location) unless locations_enabled
              uses_span = true
              out << "__span"
              index = stop
              next
            elsif slot = location_slots[name]?
              error("@#{name} requires `locations`", location) unless locations_enabled
              unless used_names.includes?(name)
                used_names.add(name)
                location_bindings << Grammar::NativeLocationBinding.new(name, slot)
              end
              out << "__loc_#{name}"
              index = stop
              next
            elsif !name.empty?
              out << '@'
              index = start
              next
            end
            out << '@'
            index += 1
            next
          else
            out << char
            index += 1
          end
        end
        {out.to_s, uses_span, location_bindings}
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
