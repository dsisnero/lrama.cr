module Lrama
  class GrammarParser
    DECLARATION_START = Set(String | Symbol).new([
      "%after-pop-stack",
      "%after-reduce",
      "%after-shift",
      "%after-shift-error-token",
      "%before-reduce",
      "%categories",
      "%code",
      "%define",
      "%destructor",
      "%error-token",
      "%expect",
      "%initial-action",
      "%inline",
      "%lex-param",
      "%locations",
      "%no-stdlib",
      "%nterm",
      "%nonassoc",
      "%on_error_reduce",
      "%param",
      "%parse-param",
      "%precedence",
      "%printer",
      "%require",
      "%right",
      "%rule",
      "%start",
      "%token",
      "%type",
      "%union",
    ])

    @pending_token : Lexer::TokenValue?
    @opening_prec_seen : Bool
    @trailing_prec_seen : Bool
    @code_after_prec : Bool
    @precedence_number : Int32
    @declaration_location : Lexer::Location
    @seen_rule_section : Bool = false
    @rule_section_items : Int32 = 0
    @bison_declaration_seen : Bool = false

    def initialize(@lexer : Lexer, locations : Bool = false, define = {} of String? => String?)
      @grammar = Grammar.new
      @grammar.locations = locations
      @grammar.define = if define.is_a?(Hash(String?, String?))
                          define
                        else
                          # Compatibility conversion for narrower Crystal Hash types.
                          values = {} of String? => String?
                          define.each { |key, value| values[key] = value }
                          values
                        end
      @declaration_location = @lexer.location
      @section = :declarations
      @pending_token = nil
      @opening_prec_seen = false
      @trailing_prec_seen = false
      @code_after_prec = false
      @precedence_number = 0
    end

    def parse
      while token = next_token
        handle_token(token)
      end
      syntax_error(nil) unless @seen_rule_section && @rule_section_items > 0
      @grammar.evaluate_nodes
      @grammar
    end

    private def handle_token(token : Lexer::TokenValue)
      @declaration_location = token[1].location!
      return if handle_section_token(token)
      if @section == :rules
        return if handle_rules_token(token)
      end
      return if handle_declaration_token(token)
      syntax_error(token)
    end

    private def handle_section_token(token : Lexer::TokenValue)
      token_value = token[0]
      if token_value == "%{"
        syntax_error(token) if @section != :declarations || @bison_declaration_seen
        begin_c_declaration("%}")
        capture_c_declaration(:prologue, token[1].as(Lexer::Token::Token).location!)
        return true
      end
      if token_value == "%%"
        if @section == :rules
          syntax_error(token) if @rule_section_items == 0
          capture_epilogue
        else
          @seen_rule_section = true
          advance_section
        end
        return true
      end
      false
    end

    private def handle_declaration_token(token : Lexer::TokenValue)
      return false unless @section == :declarations

      token_value = token[0]
      return true if handle_declaration_prefix(token)
      @bison_declaration_seen = true

      if token_value == "%rule"
        parse_rule_declaration
        return true
      end
      if token_value == "%no-stdlib"
        @grammar.nodes << Grammar::Node::NoStdlibDecl.new(location: @declaration_location)
        return true
      end
      if token_value == "%locations"
        @grammar.nodes << Grammar::Node::LocationsDecl.new(location: @declaration_location)
        return true
      end

      handled = handle_declaration_with_param(token_value) ||
                handle_declaration_without_param(token_value) ||
                handle_declaration_lists(token_value) ||
                handle_declaration_ident(token_value)
      return handled if handled

      handle_precedence_or_start(token_value)
    end

    private def handle_declaration_prefix(token : Lexer::TokenValue)
      token_value = token[0]
      if handle_separator(token_value)
        syntax_error(token) unless @bison_declaration_seen
        return true
      end
      if token_value == "%require"
        syntax_error(token) if @bison_declaration_seen
        parse_require
        return true
      end
      false
    end

    private def handle_rules_token(token : Lexer::TokenValue)
      token_value = token[0]
      if handle_separator(token_value)
        syntax_error(token) if @rule_section_items == 0
        return true
      end

      if token_value == :IDENT_COLON
        parse_rule(token[1].as(Lexer::Token::Ident))
        @rule_section_items += 1
        return true
      end

      if token_value == "%rule"
        parse_rule_declaration
        @rule_section_items += 1
        return true
      end

      if rule_section_declaration?(token_value) && handle_declaration_token_anywhere(token_value)
        consume_semicolons(required: true)
        @rule_section_items += 1
        return true
      end
      false
    end

    private def rule_section_declaration?(value : String | Symbol)
      case value
      when "%union", "%destructor", "%printer", "%error-token",
           "%on_error_reduce", "%after-shift", "%before-reduce", "%after-reduce",
           "%after-shift-error-token", "%after-pop-stack", "%token",
           "%type", "%nterm", "%left", "%right", "%nonassoc",
           "%precedence", "%start"
        true
      else
        false
      end
    end

    private def handle_declaration_token_anywhere(token_value : String | Symbol)
      if token_value == "%no-stdlib"
        @grammar.nodes << Grammar::Node::NoStdlibDecl.new(location: @declaration_location)
        return true
      end
      if token_value == "%locations"
        @grammar.nodes << Grammar::Node::LocationsDecl.new(location: @declaration_location)
        return true
      end

      handled = handle_declaration_with_param(token_value) ||
                handle_declaration_without_param(token_value) ||
                handle_declaration_lists(token_value) ||
                handle_declaration_ident(token_value)
      return handled if handled

      handle_precedence_or_start(token_value)
    end

    private def handle_separator(token_value : String | Symbol)
      token_value == ";"
    end

    private def handle_declaration_with_param(token_value : String | Symbol)
      case token_value
      when "%union"
        parse_union
      when "%destructor"
        parse_code_declaration(:destructor)
      when "%printer"
        parse_code_declaration(:printer)
      when "%error-token"
        parse_code_declaration(:error_token)
      when "%lexer"
        parse_lexer_spec
      when "%lex-param"
        parse_param_assignment(:lex_param)
      when "%parse-param"
        parse_param_assignment(:parse_param)
      when "%param"
        parse_param_assignment(:param)
      when "%initial-action"
        parse_initial_action
      when "%code"
        parse_percent_code
      else
        return false
      end
      true
    end

    private def handle_declaration_without_param(token_value : String | Symbol)
      case token_value
      when "%require"
        parse_require
      when "%define"
        parse_define
      when "%expect"
        parse_expect
      else
        return false
      end
      true
    end

    private def handle_declaration_lists(token_value : String | Symbol)
      case token_value
      when "%token"
        parse_token_declarations
      when "%type"
        parse_type_declarations
      when "%nterm"
        parse_nterm_declarations
      else
        return false
      end
      true
    end

    private def handle_declaration_ident(token_value : String | Symbol)
      case token_value
      when "%after-shift"
        parse_after_hook(:after_shift)
      when "%before-reduce"
        parse_after_hook(:before_reduce)
      when "%after-reduce"
        parse_after_hook(:after_reduce)
      when "%after-shift-error-token"
        parse_after_hook(:after_shift_error_token)
      when "%after-pop-stack"
        parse_after_hook(:after_pop_stack)
      when "%on_error_reduce"
        parse_on_error_reduce
      else
        return false
      end
      true
    end

    private def handle_precedence_or_start(token_value : String | Symbol)
      case token_value
      when "%left", "%right", "%precedence", "%nonassoc"
        parse_precedence_kind(token_value.as(String))
      when "%start"
        parse_start
      else
        return false
      end
      true
    end

    private def begin_c_declaration(end_symbol : String)
      @lexer.status = :c_declaration
      @lexer.end_symbol = end_symbol
    end

    private def end_c_declaration
      @lexer.status = :initial
      @lexer.end_symbol = nil
    end

    private def capture_c_declaration(kind : Symbol, start_location : Lexer::Location? = nil)
      token = @lexer.next_token
      raise ParseError.new("Unexpected EOF while parsing user code") unless token
      raise ParseError.new("Expected C declaration") unless token[0] == :C_DECLARATION
      code = token[1].as(Lexer::Token::UserCode)
      end_c_declaration
      if kind == :prologue
        closing = expect_token("%}")
        location = merge_rhs_locations(start_location || code.location!, closing[1].location!)
        @grammar.nodes << Grammar::Node::PrologueDecl.new(code: code, location: location)
      else
        @grammar.nodes << Grammar::Node::NativeToken.new(token: token, section: @section, location: code.location!)
      end
    end

    private def advance_section
      @section =
        case @section
        when :declarations
          :rules
        when :rules
          :epilogue
        else
          :epilogue
        end
    end

    private def next_token
      if token = @pending_token
        @pending_token = nil
        return token
      end
      @lexer.next_token
    end

    private def unread_token(token : Lexer::TokenValue)
      @pending_token = token
    end

    private def parse_require
      token = expect_token(:STRING)
      @grammar.nodes << Grammar::Node::RequireDecl.new(location: merge_rhs_locations(@declaration_location, token[1].location!))
    end

    private def parse_expect
      token = next_token || syntax_error(nil)
      syntax_error(token) unless token[0] == :INTEGER
      @grammar.nodes << Grammar::Node::ExpectDecl.new(number: token[1].as(Lexer::Token::Int).value, location: merge_rhs_locations(@declaration_location, token[1].location!))
    end

    private def parse_define
      variable = expect_token(:IDENTIFIER)[1]
      last = variable.location!
      value = nil
      if token = next_token
        case token[0]
        when "{"
          value = expect_value_token.try(&.[1].text_value)
          last = expect_token("}")[1].location!
        when :IDENTIFIER, :STRING
          value = token[1].text_value
          last = token[1].location!
        else
          unread_token(token)
        end
      end
      @grammar.nodes << Grammar::Node::DefineDecl.new(variable: variable.text_value, value: value, location: merge_rhs_locations(@declaration_location, last))
    end

    private def expect_value_token
      token = next_token || syntax_error(nil)
      if token[0] == "}"
        unread_token(token)
        return
      end
      syntax_error(token) unless token[0] == :IDENTIFIER || token[0] == :STRING
      token
    end

    private def expect_token(kind : Symbol | String)
      token = next_token || syntax_error(nil)
      syntax_error(token) unless token[0] == kind
      token
    end

    private def parse_start
      token = expect_token(:IDENTIFIER)
      @grammar.nodes << Grammar::Node::StartDecl.new(id: token[1].as(Lexer::Token::Ident), location: merge_rhs_locations(@declaration_location, token[1].location!))
    end

    private def parse_on_error_reduce
      ids = [] of Lexer::Token::Ident
      loop do
        token = next_token
        break unless token
        if token[0] == :IDENTIFIER
          ids << token[1].as(Lexer::Token::Ident)
          next
        end
        unread_token(token)
        break
      end
      syntax_error(@pending_token) if ids.empty?
      @grammar.nodes << Grammar::Node::OnErrorReduceDecl.new(
        ids: ids,
        location: merge_rhs_locations(@declaration_location, ids.last.location!)
      )
    end

    private def parse_after_hook(kind : Symbol)
      id = expect_token(:IDENTIFIER)[1].as(Lexer::Token::Ident)
      location = merge_rhs_locations(@declaration_location, id.location!)
      node = case kind
             when :after_shift             then Grammar::Node::AfterShiftDecl.new(id: id, location: location)
             when :before_reduce           then Grammar::Node::BeforeReduceDecl.new(id: id, location: location)
             when :after_reduce            then Grammar::Node::AfterReduceDecl.new(id: id, location: location)
             when :after_shift_error_token then Grammar::Node::AfterShiftErrorTokenDecl.new(id: id, location: location)
             when :after_pop_stack         then Grammar::Node::AfterPopStackDecl.new(id: id, location: location)
             else                               raise "Unknown hook: #{kind}"
             end
      @grammar.nodes << node
    end

    private def reset_precs
      @opening_prec_seen = false
      @trailing_prec_seen = false
      @code_after_prec = false
    end

    private def prec_seen?
      @opening_prec_seen || @trailing_prec_seen
    end

    private def on_action_error(message : String, token : (Lexer::Token::Base | Grammar::Node::Base)? = nil)
      location = token ? (token.location || raise "Token has no source location") : @lexer.location
      raise ParseError.new(location.generate_error_message(message))
    end

    private def capture_epilogue
      begin_c_declaration("\\Z")
      token = @lexer.next_token
      raise ParseError.new("Expected epilogue user code") unless token && token[0] == :C_DECLARATION
      code = token[1].as(Lexer::Token::UserCode)
      @grammar.nodes << Grammar::Node::EpilogueDecl.new(code: code, location: merge_rhs_locations(@declaration_location, code.location!))
      end_c_declaration
      @section = :epilogue
    end

    private def parse_union
      code = parse_param_block
      @grammar.nodes << Grammar::Node::UnionDecl.new(code: code, location: code.location!)
    end

    private def parse_percent_code
      id = expect_token(:IDENTIFIER)[1].as(Lexer::Token::Ident)
      code = parse_param_block
      @grammar.nodes << Grammar::Node::CodeDecl.new(id: id, code: code, location: merge_rhs_locations(@declaration_location, code.location!))
    end

    private def parse_lexer_spec
      previous_mode = @lexer.lexer_spec_body?
      @lexer.lexer_spec_body = true
      begin
        code = parse_param_block
      ensure
        @lexer.lexer_spec_body = previous_mode
      end
      @grammar.nodes << Grammar::Node::NativeLexerDecl.new(code: code, location: merge_rhs_locations(@declaration_location, code.location!))
    end

    private def parse_code_declaration(kind : Symbol)
      code = parse_param_block
      targets = parse_ident_or_tags
      syntax_error(@pending_token) if targets.empty?
      node = case kind
             when :printer     then Grammar::Node::PrinterDecl.new(ident_or_tags: targets, code: code, location: code.location!)
             when :destructor  then Grammar::Node::DestructorDecl.new(ident_or_tags: targets, code: code, location: code.location!)
             when :error_token then Grammar::Node::ErrorTokenDecl.new(ident_or_tags: targets, code: code, location: code.location!)
             else                   raise "Unknown code declaration: #{kind}"
             end
      @grammar.nodes << node
    end

    private def parse_param_assignment(kind : Symbol)
      params = parse_param_blocks
      syntax_error(@pending_token) if params.empty?
      location = merge_rhs_locations(@declaration_location, params.last.location!)
      node = case kind
             when :lex_param   then Grammar::Node::LexParamDecl.new(params: params, location: location)
             when :parse_param then Grammar::Node::ParseParamDecl.new(params: params, location: location)
             when :param       then Grammar::Node::ParamDecl.new(params: params, location: location)
             else                   raise "Unknown param declaration: #{kind}"
             end
      @grammar.nodes << node
    end

    private def parse_initial_action
      code = parse_param_block
      @grammar.nodes << Grammar::Node::InitialActionDecl.new(code: code, location: merge_rhs_locations(@declaration_location, code.location!))
    end

    private def parse_type_declarations
      symbols = parse_symbol_declarations
      @grammar.nodes << Grammar::Node::TypeDecl.new(symbols: symbols, location: merge_rhs_locations(symbols.first.location, symbols.last.location))
    end

    private def parse_nterm_declarations
      symbols = parse_symbol_declarations
      @grammar.nodes << Grammar::Node::NtermDecl.new(symbols: symbols, location: merge_rhs_locations(symbols.first.location, symbols.last.location))
    end

    private def parse_precedence_kind(token_value : String)
      kind =
        case token_value
        when "%left"
          :left
        when "%right"
          :right
        when "%precedence"
          :precedence
        else
          :nonassoc
        end
      parse_precedence_declarations(kind)
    end

    private def parse_param_blocks
      params = [] of Lexer::Token::UserCode
      loop do
        token = next_token
        break unless token

        if token[0] == "{"
          unread_token(token)
          params << parse_param_block
          next
        end

        unread_token(token)
        break
      end
      params
    end

    private def parse_param_block
      expect_token("{")
      begin_c_declaration("}")
      code_token = expect_token(:C_DECLARATION)[1].as(Lexer::Token::UserCode)
      end_c_declaration
      expect_token("}")
      code_token
    end

    private def parse_ident_or_tags
      targets = [] of Lexer::Token::Base
      loop do
        token = next_token
        break unless token

        if token[0] == :TAG
          targets << token[1].as(Lexer::Token::Tag)
          next
        end

        if symbol = symbol_token_from(token)
          targets << symbol
          next
        end

        unread_token(token)
        break
      end
      targets
    end

    private def parse_token_declarations
      current_tag = nil
      tokens = [] of Grammar::Node::Token
      loop do
        token = next_token
        break unless token
        if token[0] == :TAG
          current_tag = token[1].as(Lexer::Token::Tag)
          following = next_token || syntax_error(nil)
          if following[0] == :IDENT_COLON
            unread_token(following)
            next
          end
          syntax_error(following) unless id_token_from(following)
          unread_token(following)
          next
        end
        if token[0] == :IDENT_COLON
          id = token[1]
          expect_token(":")
          tag = parse_native_type
          tokens << Grammar::Node::Token.new(id: id, tag: tag, location: merge_rhs_locations(id.location!, tag.location!))
          next
        end
        if id = id_token_from(token)
          tokens << parse_token_declaration(id, current_tag)
          next
        end
        unread_token(token)
        break
      end
      syntax_error(@pending_token) if tokens.empty?
      @grammar.nodes << Grammar::Node::TokenDecl.new(tokens: tokens, location: merge_rhs_locations(@declaration_location, tokens.last.location))
    end

    private def parse_token_declaration(id : Lexer::Token::Base, current_tag : Lexer::Token::Tag?)
      number = next_token
      if number && number[0] == :INTEGER
        number_token = number[1].as(Lexer::Token::Int)
      else
        unread_token(number) if number
        number_token = nil
      end
      alias_token = next_token
      if alias_token && alias_token[0] == :STRING
        alias_value = alias_token[1].as(Lexer::Token::Str)
      else
        unread_token(alias_token) if alias_token
        alias_value = nil
      end
      last = alias_value.try(&.location!) || number_token.try(&.location!) || id.location!
      Grammar::Node::Token.new(id: id, token_id: number_token.try(&.value), alias_name: alias_value.try(&.text_value), tag: current_tag, location: merge_rhs_locations(id.location!, last))
    end

    private def parse_symbol_declarations
      symbols = [] of Grammar::Node::Symbol
      tag = nil
      loop do
        token = next_token
        break unless token
        if token[0] == :TAG
          tag = token[1].as(Lexer::Token::Tag)
          following = next_token || syntax_error(nil)
          if following[0] == :IDENT_COLON
            unread_token(following)
            next
          end
          syntax_error(following) unless symbol_token_from(following)
          unread_token(following)
          next
        end
        if token[0] == :IDENT_COLON
          id = token[1]
          expect_token(":")
          native_tag = parse_native_type
          symbols << Grammar::Node::Symbol.new(id: id, tag: native_tag, location: merge_rhs_locations(id.location!, native_tag.location!))
          next
        end
        if id = symbol_token_from(token)
          symbols << Grammar::Node::Symbol.new(id: id, tag: tag, location: id.location!)
          next
        end
        unread_token(token)
        break
      end
      syntax_error(@pending_token) if symbols.empty?
      symbols
    end

    private def parse_native_type : Lexer::Token::Tag
      value, first_location, last_location = parse_native_type_union
      Lexer::Token::Tag.new("<#{value}>", location: merge_rhs_locations(first_location, last_location))
    end

    private def parse_native_type_union : Tuple(String, Lexer::Location, Lexer::Location)
      value, first_location, last_location = parse_native_type_primary
      loop do
        token = next_token
        if token && token[0] == "|"
          right, _, right_last = parse_native_type_primary
          value = "#{value} | #{right}"
          last_location = right_last
          next
        end
        unread_token(token) if token
        break
      end
      {value, first_location, last_location}
    end

    private def parse_native_type_primary : Tuple(String, Lexer::Location, Lexer::Location)
      token = next_token || syntax_error(nil)
      syntax_error(token) unless token[0] == :IDENTIFIER
      ident = token[1].as(Lexer::Token::Ident)
      value = ident.text_value.dup
      first_location = ident.location!
      last_location = first_location
      if peek_token_value == "("
        expect_token("(")
        args = [] of String
        loop do
          arg_token = next_token || syntax_error(nil)
          if arg_token[0] == ")"
            last_location = arg_token[1].location!
            break
          end
          unread_token(arg_token)
          arg_value, _, arg_last = parse_native_type_argument
          args << arg_value
          last_location = arg_last
          separator = next_token || syntax_error(nil)
          if separator[0] == ","
            next
          elsif separator[0] == ")"
            last_location = separator[1].location!
            break
          else
            syntax_error(separator)
          end
        end
        value = "#{value}(#{args.join(", ")})"
      end
      loop do
        suffix = next_token
        if suffix && suffix[0] == "?"
          value = "#{value}?"
          last_location = suffix[1].location!
          next
        end
        unread_token(suffix) if suffix
        break
      end
      {value, first_location, last_location}
    end

    private def parse_native_type_argument : Tuple(String, Lexer::Location, Lexer::Location)
      token = next_token || syntax_error(nil)
      if token[0] == :INTEGER
        integer = token[1].as(Lexer::Token::Int)
        return {integer.s_value.to_s, integer.location!, integer.location!}
      end
      unread_token(token)
      parse_native_type_union
    end

    private def parse_precedence_declarations(kind : Symbol)
      tokens = [] of Grammar::Node::Token
      tag = nil
      loop do
        token = next_token
        break unless token
        if token[0] == :TAG
          syntax_error(token) if tag && !tokens.empty? && tokens.first.tag.nil?
          tag = token[1].as(Lexer::Token::Tag)
          following = next_token || syntax_error(nil)
          syntax_error(following) unless id_token_from(following)
          unread_token(following)
          next
        end
        if id = id_token_from(token)
          tokens << Grammar::Node::Token.new(id: id, tag: tag, location: id.location!)
          next
        end
        unread_token(token)
        break
      end
      syntax_error(@pending_token) if tokens.empty?
      @grammar.nodes << Grammar::Node::PrecedenceDecl.new(type: kind, tokens: tokens, number: @precedence_number, location: merge_rhs_locations(@declaration_location, tokens.last.location))
      @precedence_number += 1
    end

    private def parse_rule_declaration
      token = next_token
      syntax_error(nil) unless token

      inline = false
      if token[0] == "%inline"
        inline = true
        token = next_token
        syntax_error(nil) unless token
      end

      case token[0]
      when :IDENT_COLON
        syntax_error(token) unless inline
        rule_name = token[1].as(Lexer::Token::Ident).text_value
        colon = expect_token(":")[1]
        rhs_list = parse_parameterized_rhs_list
        last = parameterized_last_location(rhs_list, colon.location!)
        @grammar.nodes << Grammar::Node::ParameterizedRule.new(name: rule_name, parameters: [] of Lexer::Token::Base, rhs_list: rhs_list, is_inline: true, location: merge_rhs_locations(@declaration_location, last))
      when :IDENTIFIER
        rule_name = token[1].text_value
        expect_token("(")
        args = parse_rule_args
        expect_token(")")
        tag = nil
        if !inline
          tag_token = next_token
          if tag_token && tag_token[0] == :TAG
            tag = tag_token[1].as(Lexer::Token::Tag)
          else
            unread_token(tag_token) if tag_token
          end
        end
        colon = expect_token(":")[1]
        rhs_list = parse_parameterized_rhs_list
        last = parameterized_last_location(rhs_list, colon.location!)
        @grammar.nodes << Grammar::Node::ParameterizedRule.new(name: rule_name, parameters: args, rhs_list: rhs_list, tag: tag, is_inline: inline, location: merge_rhs_locations(@declaration_location, last))
      else
        syntax_error(token)
      end

      consume_semicolons(required: @section == :rules)
    end

    private def parameterized_last_location(rhs_list : Array(Array(Grammar::Node::Base)), fallback : Lexer::Location)
      rhs_list.flatten.last?.try(&.location) || fallback
    end

    private def parse_rule_args
      args = [] of Lexer::Token::Base
      token = expect_token(:IDENTIFIER)
      args << token[1]

      loop do
        token = next_token
        break unless token
        break unless token[0] == ","
        token = expect_token(:IDENTIFIER)
        args << token[1]
      end
      unread_token(token) if token
      args
    end

    private def parse_rule(lhs_token : Lexer::Token::Ident)
      alias_name = parse_named_ref
      expect_token(":")
      parse_rhs_list.each do |rhs|
        @grammar.nodes << Grammar::Node::Rule.new(id: lhs_token, alias_name: alias_name, rhs: rhs, location: lhs_token.location!)
      end
      consume_semicolons
    end

    private def parse_parameterized_rhs_list
      list = [] of Array(Grammar::Node::Base)
      list << parse_parameterized_rhs
      loop do
        token = next_token
        break unless token
        if token[0] == "|"
          list << parse_parameterized_rhs
          next
        end
        unread_token(token)
        break
      end
      list
    end

    private def parse_parameterized_rhs
      reset_precs
      builder = [] of Grammar::Node::Base

      loop do
        token = next_token
        break unless token

        token_value = token[0]
        if rhs_terminator?(token_value)
          unread_token(token)
          break
        end

        handled = handle_parameterized_rhs_token(builder, token)
        unless handled
          unread_token(token)
          break
        end
      end

      builder
    end

    private def parse_rhs_list
      list = [] of Array(Grammar::Node::Base)
      list << parse_rhs
      loop do
        token = next_token
        break unless token
        if token[0] == "|"
          list << parse_rhs
          next
        end
        unread_token(token)
        break
      end

      list.each do |builder|
        if builder.count { |node| !node.is_a?(Grammar::Node::RuleRhs::Action) && !node.is_a?(Grammar::Node::RuleRhs::Prec) } > 1
          empties = builder.select(Grammar::Node::RuleRhs::Empty)
          empties.each do |empty|
            on_action_error("%empty on non-empty rule", empty)
          end
        end
      end

      list
    end

    private def parse_rhs
      reset_precs
      builder = [] of Grammar::Node::Base

      loop do
        token = next_token
        break unless token

        token_value = token[0]
        if rhs_terminator?(token_value)
          unread_token(token)
          break
        end

        handled = handle_rhs_token(builder, token)
        unless handled
          unread_token(token)
          break
        end
      end

      builder
    end

    private def handle_parameterized_rhs_token(builder : Array(Grammar::Node::Base), token : Lexer::TokenValue)
      token_value = token[0]
      return handle_parameterized_rhs_empty(builder, token) if token_value == "%empty"
      return handle_parameterized_rhs_prec(builder, token) if token_value == "%prec"
      return handle_parameterized_rhs_action(builder, token) if token_value == "{"
      if token_value == :IDENTIFIER && peek_token_value == "("
        return handle_parameterized_rhs_instantiate(builder, token[1].as(Lexer::Token::Ident))
      end

      if symbol = symbol_token_from(token)
        return handle_parameterized_rhs_symbol(builder, symbol)
      end

      false
    end

    private def handle_parameterized_rhs_empty(builder : Array(Grammar::Node::Base), token : Lexer::TokenValue)
      return true if builder.empty?
      on_action_error("%empty on non-empty rule", token[1].as(Lexer::Token::Base))
    end

    private def handle_parameterized_rhs_prec(builder : Array(Grammar::Node::Base), token : Lexer::TokenValue)
      on_action_error("multiple %prec in a rule", token[1].as(Lexer::Token::Base)) if prec_seen?
      sym = parse_symbol_required
      if builder.empty?
        @opening_prec_seen = true
      else
        @trailing_prec_seen = true
      end
      builder << Grammar::Node::RuleRhs::Prec.new(token: sym, location: sym.location!)
      true
    end

    private def handle_parameterized_rhs_action(builder : Array(Grammar::Node::Base), token : Lexer::TokenValue)
      unread_token(token)
      user_code = parse_action
      named_ref = parse_named_ref
      builder << Grammar::Node::RuleRhs::Action.new(code: user_code, alias_name: named_ref, location: user_code.location!)
      true
    end

    private def handle_parameterized_rhs_instantiate(builder : Array(Grammar::Node::Base), ident : Lexer::Token::Ident)
      on_action_error("intermediate %prec in a rule", ident) if @trailing_prec_seen
      expect_token("(")
      args = parse_parameterized_args
      closing = expect_token(")")[1].as(Lexer::Token::Base)
      named_ref = parse_named_ref
      tag = parse_optional_tag
      builder << Grammar::Node::RuleRhs::InstantiateRule.new(
        name: ident.text_value,
        location: merge_rhs_locations(ident.location!, tag.try(&.location!) || closing.location!),
        alias_name: named_ref,
        args: args,
        lhs_tag: tag
      )
      true
    end

    private def handle_parameterized_rhs_symbol(builder : Array(Grammar::Node::Base), symbol : Lexer::Token::Base)
      on_action_error("intermediate %prec in a rule", symbol) if @trailing_prec_seen
      suffix = parse_parameterized_suffix
      if suffix
        builder << Grammar::Node::RuleRhs::InstantiateRule.new(
          name: suffix[0],
          location: symbol.location!,
          args: [Grammar::Node::RuleRhs.symbol(symbol)] of Grammar::Node::RuleRhs::Value
        )
      else
        named_ref = parse_named_ref
        builder << Grammar::Node::RuleRhs::Symbol.new(token: symbol, alias_name: named_ref, location: symbol.location!)
      end
      true
    end

    private def handle_rhs_token(builder : Array(Grammar::Node::Base), token : Lexer::TokenValue)
      token_value = token[0]
      return handle_rhs_empty(builder, token) if token_value == "%empty"
      return handle_rhs_prec(builder, token) if token_value == "%prec"
      return handle_rhs_action(builder, token) if token_value == "{"
      if token_value == :IDENTIFIER && peek_token_value == "("
        return handle_rhs_instantiate(builder, token[1].as(Lexer::Token::Ident))
      end

      if symbol = symbol_token_from(token)
        return handle_rhs_symbol(builder, symbol)
      end

      false
    end

    private def handle_rhs_empty(builder : Array(Grammar::Node::Base), token : Lexer::TokenValue)
      builder.push(Grammar::Node::RuleRhs::Empty.new(location: token[1].as(Lexer::Token::Base).location!))
      true
    end

    private def handle_rhs_prec(builder : Array(Grammar::Node::Base), token : Lexer::TokenValue)
      on_action_error("multiple %prec in a rule", token[1].as(Lexer::Token::Base)) if prec_seen?
      sym = parse_symbol_required
      if builder.empty?
        @opening_prec_seen = true
      else
        @trailing_prec_seen = true
      end
      builder << Grammar::Node::RuleRhs::Prec.new(token: sym, location: sym.location!)
      true
    end

    private def handle_rhs_action(builder : Array(Grammar::Node::Base), token : Lexer::TokenValue)
      unread_token(token)
      user_code = parse_action
      named_ref = parse_named_ref
      tag = parse_optional_tag
      builder.push(Grammar::Node::RuleRhs::Action.new(code: user_code, alias_name: named_ref, tag: tag, location: user_code.location!))
      true
    end

    private def handle_rhs_instantiate(builder : Array(Grammar::Node::Base), ident : Lexer::Token::Ident)
      on_action_error("intermediate %prec in a rule", ident) if @trailing_prec_seen
      expect_token("(")
      args = parse_parameterized_args
      expect_token(")")
      named_ref = parse_named_ref
      tag = parse_optional_tag
      token = Grammar::Node::RuleRhs::InstantiateRule.new(
        name: ident.text_value,
        location: merge_rhs_locations(ident.location!, tag.try(&.location!)),
        args: args,
        lhs_tag: tag,
        alias_name: named_ref
      )
      builder.push(token)
      true
    end

    private def handle_rhs_symbol(builder : Array(Grammar::Node::Base), symbol : Lexer::Token::Base)
      on_action_error("intermediate %prec in a rule", symbol) if @trailing_prec_seen
      suffix = parse_parameterized_suffix
      if suffix
        named_ref = parse_named_ref
        tag = parse_optional_tag
        inst = Grammar::Node::RuleRhs::InstantiateRule.new(
          name: suffix[0],
          location: merge_rhs_locations(symbol.location!, tag.try(&.location!)),
          args: [Grammar::Node::RuleRhs.symbol(symbol)] of Grammar::Node::RuleRhs::Value,
          lhs_tag: tag,
          alias_name: named_ref
        )
        builder.push(inst)
      else
        named_ref = parse_named_ref
        builder.push(Grammar::Node::RuleRhs::Symbol.new(token: symbol, alias_name: named_ref, location: symbol.location!))
      end
      true
    end

    private def merge_rhs_locations(first : Lexer::Location, last : Lexer::Location?)
      return first unless last
      Lexer::Location.new(first.grammar_file, first.first_line, first.first_column, last.last_line, last.last_column)
    end

    private def parse_named_ref
      token = next_token
      return unless token
      unless token[0] == "["
        unread_token(token)
        return
      end
      ident = expect_token(:IDENTIFIER)
      expect_token("]")
      ident[1].text_value
    end

    private def parse_action
      token = expect_token("{")
      if prec_seen?
        on_action_error("multiple User_code after %prec", token[1].as(Lexer::Token::Base)) if @code_after_prec
        @code_after_prec = true
      end
      begin_c_declaration("}")
      code_token = expect_token(:C_DECLARATION)[1].as(Lexer::Token::UserCode)
      end_c_declaration
      expect_token("}")
      code_token
    end

    private def parse_parameterized_args
      args = [] of Grammar::Node::RuleRhs::Value
      args << parse_parameterized_arg
      loop do
        token = next_token
        break unless token
        if token[0] == ","
          args << parse_parameterized_arg
          next
        end
        unread_token(token)
        break
      end
      args
    end

    private def parse_parameterized_arg
      token = next_token
      syntax_error(nil) unless token

      if token[0] == :IDENTIFIER && peek_token_value == "("
        ident = token[1].as(Lexer::Token::Ident)
        expect_token("(")
        args = parse_parameterized_args
        closing = expect_token(")")[1].as(Lexer::Token::Base)
        return Grammar::Node::RuleRhs::InstantiateRule.new(
          name: ident.text_value,
          location: merge_rhs_locations(ident.location!, closing.location!),
          args: args
        )
      end

      symbol = symbol_token_from(token)
      syntax_error(token) unless symbol

      suffix = parse_parameterized_suffix
      return Grammar::Node::RuleRhs.symbol(symbol) unless suffix

      Grammar::Node::RuleRhs::InstantiateRule.new(
        name: suffix[0],
        location: merge_rhs_locations(symbol.location!, suffix[1]),
        args: [Grammar::Node::RuleRhs.symbol(symbol)] of Grammar::Node::RuleRhs::Value
      )
    end

    private def parse_parameterized_suffix
      token = next_token
      return unless token
      unless token[0] == "?" || token[0] == "+" || token[0] == "*"
        unread_token(token)
        return
      end

      name = case token[0]
             when "?"
               "option"
             when "+"
               "nonempty_list"
             else
               "list"
             end
      {name, token[1].as(Lexer::Token::Base).location!}
    end

    private def parse_optional_tag
      token = next_token
      return unless token
      return token[1].as(Lexer::Token::Tag) if token[0] == :TAG
      unread_token(token)
      nil
    end

    private def parse_symbol_required
      token = next_token
      syntax_error(nil) unless token
      symbol = symbol_token_from(token)
      syntax_error(token) unless symbol
      symbol
    end

    private def rhs_terminator?(token_value : String | Symbol)
      return true if token_value == "|"
      return true if token_value == ";"
      return true if token_value == "%%"
      return true if token_value == :IDENT_COLON
      return true if declaration_start?(token_value)
      false
    end

    private def declaration_start?(token_value : String | Symbol)
      DECLARATION_START.includes?(token_value)
    end

    private def consume_semicolons(*, required : Bool = false)
      token = next_token
      syntax_error(token) if required && (!token || token[0] != ";")
      while token && token[0] == ";"
        token = next_token
      end
      unread_token(token) if token
    end

    private def syntax_error(token : Lexer::TokenValue?)
      if token
        value = token[1]
        label = case value
                when Lexer::Token::Int   then value.s_value
                when Lexer::Token::Token then value.text_value.inspect
                else                          "'#{value.text_value}'"
                end
        kind = token[0].is_a?(String) ? token[0].inspect : token[0].to_s
        message = "parse error on value #{label} (#{kind})"
        location = value.location!
      else
        message = "parse error on value \"$\" ($end)"
        location = @lexer.location
      end
      raise ParseError.new(location.generate_error_message(message))
    end

    private def peek_token_value
      token = next_token
      return unless token
      unread_token(token)
      token[0]
    end

    private def symbol_token_from(token : Lexer::TokenValue)
      token[1] if token[0] == :IDENTIFIER || token[0] == :CHARACTER || token[0] == :STRING
    end

    private def id_token_from(token : Lexer::TokenValue)
      token[1] if token[0] == :IDENTIFIER || token[0] == :CHARACTER
    end
  end
end
