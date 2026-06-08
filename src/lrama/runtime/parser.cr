require "codespan"

module Lrama
  module Runtime
    abstract class Parser
      include CstParser

      getter? debug : Bool
      getter diagnostics : Array(Codespan::Reporting::Diagnostic)

      def initialize(@debug : Bool = false)
        @state_stack = [] of Int32
        @value_stack = [] of Value
        @location_stack = [] of Location?
        @error_status = 0
        @in_error_state = false # Active error state to prevent cascading errors
        @diagnostics = [] of Codespan::Reporting::Diagnostic
        @lookahead_buffer = [] of Token
        @lookahead_pos = 0
      end

      abstract def yypact : Array(Int32)
      abstract def yypgoto : Array(Int32)
      abstract def yydefact : Array(Int32)
      abstract def yydefgoto : Array(Int32)
      abstract def yytable : Array(Int32)
      abstract def yycheck : Array(Int32)
      abstract def yyr1 : Array(Int32)
      abstract def yyr2 : Array(Int32)
      abstract def yylast : Int32
      abstract def yyntokens : Int32
      abstract def yypact_ninf : Int32
      abstract def yytable_ninf : Int32
      abstract def yyfinal : Int32
      abstract def error_symbol : Int32
      abstract def eof_symbol : Int32
      abstract def reduce(rule : Int32, values : Array(Value), locations : Array(Location?)) : Value
      abstract def error_recovery? : Bool
      abstract def has_locations? : Bool

      # Get current lookahead token (for semantic predicates)
      # Returns nil if no lookahead available
      protected def lookahead_token : Token?
        peek_token(1)
      end

      # Peek ahead N tokens (for semantic predicates)
      # Returns nil if not enough lookahead available
      protected def peek_token(n : Int32 = 1) : Token?
        # Ensure we have enough tokens in buffer
        while @lookahead_buffer.size < @lookahead_pos + n
          # Fetch next token from lexer
          if lexer = @current_lexer
            token = lexer.next_token
            @lookahead_buffer << token
          else
            return nil
          end
        end

        @lookahead_buffer[@lookahead_pos + n - 1] if @lookahead_pos + n - 1 < @lookahead_buffer.size
      end

      # Consume lookahead token (advance buffer position)
      protected def consume_lookahead : Token?
        return nil if @lookahead_pos >= @lookahead_buffer.size
        token = @lookahead_buffer[@lookahead_pos]
        @lookahead_pos += 1
        token
      end

      # Reset lookahead buffer (called at start of parse)
      protected def reset_lookahead
        @lookahead_buffer.clear
        @lookahead_pos = 0
      end

      # Check if a rule is a semantic predicate
      # Override in generated parser to return true for predicate rules
      protected def predicate_rule?(rule : Int32) : Bool
        false
      end

      # Handle predicate failure - treat as syntax error
      protected def on_predicate_failure(rule : Int32, message : String? = nil)
        @in_error_state = true
        error_msg = message || "semantic predicate failed"
        @diagnostics << Codespan::Reporting::Diagnostic.error.with_message(error_msg)
      end

      protected def value_stack
        @value_stack
      end

      protected def location_stack
        @location_stack
      end

      # Lookahead buffer for semantic predicates
      @lookahead_buffer : Array(Token)
      @lookahead_pos : Int32
      @current_lexer : Lexer?

      private EMPTY_LOCATIONS = [] of Location?

      # ameba:disable Metrics/CyclomaticComplexity
      def parse(lexer : Lexer) : Int32
        reset_stacks
        reset_lookahead
        @current_lexer = lexer
        state = 0
        lookahead = nil.as(Token?)
        repair_tokens = nil.as(Array(Token)?)
        repair_index = 0
        repair_backup = nil.as(Token?)
        parser_action = :push_state
        next_state = nil.as(Int32?)
        rule = nil.as(Int32?)

        loop do
          case parser_action
          when :syntax_error
            token = lookahead || Token.new(error_symbol)
            return 1 unless error_recovery?

            # Set active error state
            @in_error_state = true

            if lookahead && repair_tokens.nil?
              if terms = compute_repair_terms(lookahead.sym)
                repair_tokens = terms.map { |sym| build_repair_token(sym) }
                repair_backup = lookahead
                repair_index = 0
                lookahead = nil
                parser_action = :decide_parser_action
                next
              end
            end
            if @error_status == 3 && lookahead
              return 1 if lookahead.sym == eof_symbol
              lookahead = nil
            end
            if @error_status == 0
              expected = expected_tokens(state)
              on_error(token, expected)
            end
            @error_status = 3
            if recovered_state = enhanced_recover_from_error(token, lookahead)
              state = recovered_state
              @value_stack << nil
              @location_stack << token.location if has_locations?
              lookahead = nil if lookahead && lookahead.sym == error_symbol
              parser_action = :push_state
            else
              return 1
            end
          when :accept
            debug_print("accept")
            return 0
          when :push_state
            debug_print("push_state #{state}")
            @state_stack << state

            if state == yyfinal
              parser_action = :accept
              next
            end

            parser_action = :decide_parser_action
            next
          when :decide_parser_action
            debug_print("decide_parser_action")
            offset = yypact[state]
            if offset == yypact_ninf
              parser_action = :yydefault
              next
            end

            if lookahead.nil?
              if repair_tokens
                if repair_index < repair_tokens.size
                  lookahead = repair_tokens[repair_index]
                  repair_index += 1
                else
                  lookahead = repair_backup
                  repair_backup = nil
                  repair_tokens = nil
                  repair_index = 0
                end
              end
            end
            lookahead ||= consume_lookahead
            unless lookahead
              # Fetch token if buffer is empty
              lookahead = peek_token(1)
              @lookahead_pos += 1 if lookahead
            end

            unless lookahead
              parser_action = :syntax_error
              next
            end

            token_sym = lookahead.sym
            if token_sym == error_symbol
              parser_action = :syntax_error
              next
            end

            idx = offset + token_sym
            if idx < 0 || idx > yylast
              parser_action = :yydefault
              next
            end
            if yycheck[idx] != token_sym
              parser_action = :yydefault
              next
            end

            action = yytable[idx]
            if action == yytable_ninf
              parser_action = :syntax_error
              next
            end

            if action > 0
              next_state = action
              parser_action = :yyshift
              next
            end

            rule = -action
            parser_action = :yyreduce
          when :yyshift
            raise "next_state is not set" unless next_state
            token = lookahead || raise "lookahead token is missing"
            debug_print("shift #{token.sym}")

            @value_stack << token.value
            @location_stack << token.location if has_locations?
            @error_status -= 1 if @error_status > 0

            # Clear active error state when we successfully consume a token
            @in_error_state = false if @error_status == 0

            lookahead = nil
            state = next_state
            next_state = nil
            parser_action = :push_state
          when :yydefault
            debug_print("yydefault")
            rule = yydefact[state]
            if rule == 0
              parser_action = :syntax_error
            else
              parser_action = :yyreduce
            end
          when :yyreduce
            raise "rule is not set" unless rule
            debug_print("reduce #{rule}")

            rhs_length = yyr2[rule]
            _stack_base = @value_stack.size - rhs_length
            rhs_locations = has_locations? ? pop_locations(rhs_length) : EMPTY_LOCATIONS
            @state_stack.pop(rhs_length)
            state = @state_stack.last? || raise "state stack is empty after reduce"

            lhs_symbol = yyr1[rule]
            lhs_nterm = lhs_symbol - yyntokens

            value = reduce(rule, @value_stack, rhs_locations)

            # Check for predicate failure
            if predicate_rule?(rule)
              # Predicate rules should return boolean
              # If false, treat as syntax error
              if value == false || (value.responds_to?(:predicate_failed?) && value.predicate_failed?)
                on_predicate_failure(rule)
                parser_action = :syntax_error
                next
              end
              # For successful predicates, value should be nil or ignored
              value = nil
            end

            location = has_locations? ? reduce_location(rule, rhs_locations) : nil
            @value_stack.pop(rhs_length)

            offset = yypgoto[lhs_nterm]
            if offset == yypact_ninf
              state = yydefgoto[lhs_nterm]
            else
              idx = offset + state
              if idx < 0 || idx > yylast || yycheck[idx] != state
                state = yydefgoto[lhs_nterm]
              else
                state = yytable[idx]
              end
            end

            @value_stack << value
            @location_stack << location if has_locations?
            rule = nil
            parser_action = :push_state
          else
            raise "Unknown parser action: #{parser_action}"
          end
        end
      end

      # ameba:enable Metrics/CyclomaticComplexity

      protected def reduce_location(_rule : Int32, rhs_locations : Array(Location?))
        return if rhs_locations.empty?
        Location.merge(rhs_locations.first?, rhs_locations.last?)
      end

      protected def on_error(_token : Token)
      end

      protected def build_repair_token(sym : Int32) : Token
        Token.new(sym)
      end

      private def recover_from_error(token : Token)
        error_sym = error_symbol

        # Strategy 1: Try error token in current state
        if state = @state_stack.last?
          offset = yypact[state]
          if offset != yypact_ninf
            idx = offset + error_sym
            if idx >= 0 && idx <= yylast && yycheck[idx] == error_sym && (action = yytable[idx]) > 0
              return action
            end
          end
        end

        # Strategy 2: Panic-mode recovery - pop states until we can shift error token
        loop do
          state = @state_stack.last?
          return unless state

          offset = yypact[state]
          if offset != yypact_ninf
            idx = offset + error_sym
            if idx >= 0 && idx <= yylast && yycheck[idx] == error_sym && (action = yytable[idx]) > 0
              return action
            end
          end

          @state_stack.pop
          @value_stack.pop?
          @location_stack.pop? if has_locations?
        end
      end

      # Enhanced error recovery with multiple strategies
      private def enhanced_recover_from_error(token : Token, lookahead : Token?) : Int32?
        # Strategy 1: Try basic recovery first
        if state = recover_from_error(token)
          return state
        end

        # Strategy 2: Try synchronization recovery
        if lookahead && lookahead.sym != eof_symbol
          current_state = @state_stack.last?
          if current_state
            if state = sync_recovery(current_state, lookahead)
              @diagnostics << Codespan::Reporting::Diagnostic.error
                .with_message("Synchronizing on token: #{token_name(lookahead.sym)}")
              return state
            end
          end
        end

        # Strategy 3: If we have lookahead, try skipping it
        if lookahead && lookahead.sym != eof_symbol
          # Try to recover after skipping the problematic token
          # This simulates "advance input token" strategy
          @diagnostics << Codespan::Reporting::Diagnostic.error
            .with_message("Skipping unexpected token: #{token_name(lookahead.sym)}")

          # Return current state (parser will consume lookahead as error)
          return @state_stack.last?
        end

        # Strategy 4: Provide helpful error message
        if current_state = @state_stack.last?
          follow_tokens = compute_follow_tokens(current_state)
          if !follow_tokens.empty?
            @diagnostics << Codespan::Reporting::Diagnostic.error
              .with_message("Expected one of: #{follow_tokens.join(", ")}")
          end
        end

        nil
      end

      # Compute tokens that can follow current state (simplified)
      private def compute_follow_tokens(state : Int32) : Array(String)
        tokens = [] of String

        # Strategy 1: Tokens that can be shifted in current state
        offset = yypact[state]
        if offset != yypact_ninf
          limit = yyntokens
          token = 0
          while token < limit
            if token != error_symbol && token != eof_symbol
              idx = offset + token
              if idx >= 0 && idx <= yylast && yycheck[idx] == token
                action = yytable[idx]
                if action != yytable_ninf && action > 0 # Valid shift
                  tokens << token_name(token)
                end
              end
            end
            token += 1
          end
        end

        # Strategy 2: If state has default reduction, tokens that can follow the reduced non-terminal
        rule = yydefact[state]
        if rule > 0
          lhs = yyr1[rule]
          if lhs >= yyntokens
            # Non-terminal - tokens that can follow it in any state
            # This is simplified - in full implementation we'd compute FOLLOW sets
            nterm = lhs - yyntokens
            # For now, just add common tokens that might follow
            tokens << "';'" << "'}'" << "')'" if tokens.empty?
          end
        end

        tokens.uniq
      end

      # Enhanced recovery: try to synchronize on common tokens
      private def sync_recovery(current_state : Int32, lookahead : Token?) : Int32?
        return unless lookahead

        # Try to find a state where we can shift the lookahead
        state_stack_copy = @state_stack.dup
        value_stack_copy = @value_stack.dup
        location_stack_copy = @location_stack.dup if has_locations?

        while !state_stack_copy.empty?
          state = state_stack_copy.last

          # Check if we can shift lookahead from this state
          offset = yypact[state]
          if offset != yypact_ninf
            idx = offset + lookahead.sym
            if idx >= 0 && idx <= yylast && yycheck[idx] == lookahead.sym
              action = yytable[idx]
              if action != yytable_ninf && action > 0
                # Found a state where we can shift lookahead
                # Restore stacks to this point
                @state_stack = state_stack_copy
                @value_stack = value_stack_copy
                if has_locations? && location_stack_copy
                  @location_stack = location_stack_copy
                end
                return action
              end
            end
          end

          # Pop and try parent state
          state_stack_copy.pop
          value_stack_copy.pop?
          if has_locations? && location_stack_copy
            location_stack_copy.pop?
          end
        end

        nil
      end

      # Compute expected tokens for current state
      private def expected_tokens(state : Int32) : Array(String)
        tokens = [] of String

        offset = yypact[state]
        return tokens if offset == yypact_ninf

        limit = yyntokens
        token = 0
        while token < limit
          if token != error_symbol && token != eof_symbol
            idx = offset + token
            if idx >= 0 && idx <= yylast && yycheck[idx] == token
              # This token is valid in current state
              tokens << token_name(token)
            end
          end
          token += 1
        end

        tokens
      end

      # Get token name for error reporting
      protected def token_name(sym : Int32) : String
        # Default implementation returns symbol number
        # Subclasses should override with actual token names
        "token##{sym}"
      end

      private def compute_repair_terms(lookahead_sym : Int32) : Array(Int32)?
        return nil unless error_recovery?

        max_repair = 3
        queue = [] of Tuple(Array(Int32), Array(Int32))
        queue << {@state_stack.dup, [] of Int32}

        until queue.empty?
          state_stack, terms = queue.shift
          state = state_stack.last?
          next unless state

          offset = yypact[state]
          next if offset == yypact_ninf

          limit = yyntokens
          token = 0
          while token < limit
            if token != error_symbol
              idx = offset + token
              if idx >= 0 && idx <= yylast && yycheck[idx] == token
                if terms.size + 1 <= max_repair
                  new_stack = state_stack.dup
                  if process_repairs(new_stack, token)
                    return terms if token == lookahead_sym
                    queue << {new_stack, terms + [token]}
                  end
                end
              end
            end
            token += 1
          end
        end

        nil
      end

      private def process_repairs(state_stack : Array(Int32), token : Int32) : Bool
        yystate = state_stack.last? || return false
        yytoken = token

        loop do
          offset = yypact[yystate]
          if offset == yypact_ninf
            rule = yydefact[yystate]
            return false if rule == 0
            yystate = reduce_state(state_stack, rule)
            return false unless yystate
            next
          end

          idx = offset + yytoken
          if idx < 0 || idx > yylast || yycheck[idx] != yytoken
            rule = yydefact[yystate]
            return false if rule == 0
            yystate = reduce_state(state_stack, rule)
            return false unless yystate
            next
          end

          action = yytable[idx]
          return false if action == yytable_ninf

          if action > 0
            state_stack << action
            return true
          end

          rule = -action
          yystate = reduce_state(state_stack, rule)
          return false unless yystate
        end
      end

      private def reduce_state(state_stack : Array(Int32), rule : Int32) : Int32?
        rhs_length = yyr2[rule]
        rhs_length.times { state_stack.pop? }
        prev_state = state_stack.last?
        return nil unless prev_state

        lhs_symbol = yyr1[rule]
        lhs_nterm = lhs_symbol - yyntokens

        offset = yypgoto[lhs_nterm]
        next_state =
          if offset == yypact_ninf
            yydefgoto[lhs_nterm]
          else
            idx = offset + prev_state
            if idx < 0 || idx > yylast || yycheck[idx] != prev_state
              yydefgoto[lhs_nterm]
            else
              yytable[idx]
            end
          end

        state_stack << next_state
        next_state
      end

      private def pop_values(count : Int32)
        return [] of Value if count <= 0
        @value_stack.pop(count)
      end

      private def pop_locations(count : Int32)
        return [] of Location? if count <= 0
        @location_stack.pop(count)
      end

      private def reset_stacks
        @state_stack.clear
        @value_stack.clear
        @location_stack.clear
        @error_status = 0
      end

      # Check if parser is in active error state (no new errors should be reported)
      protected def in_error_state? : Bool
        @in_error_state
      end

      # Report syntax error using codespan diagnostics
      protected def on_error(token : Token, expected_tokens : Array(String)? = nil)
        return if in_error_state?

        message = "syntax error"
        if expected_tokens && !expected_tokens.empty?
          if expected_tokens.size == 1
            message = "syntax error, expected: #{expected_tokens.first}"
          else
            message = "syntax error, expected one of: #{expected_tokens.join(", ")}"
          end
        end

        diagnostic = Codespan::Reporting::Diagnostic.error.with_message(message)

        # TODO: Add location support when we have byte offsets
        # For now, report error without location
        # if location = token.location
        #   # Add label with token location
        #   range = location.start...location.end
        #   label = Codespan::Reporting::Label.primary(0, range)
        #   diagnostic = diagnostic.with_label(label)
        # end

        @diagnostics << diagnostic
      end

      private def debug_print(message : String)
        return unless @debug
        STDERR.puts(message)
      end
    end
  end
end
