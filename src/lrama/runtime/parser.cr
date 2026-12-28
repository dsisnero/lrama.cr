require "codespan"

module Lrama
  module Runtime
    # Shared parser engine parameterized by semantic values, tokens and lexer interface.
    abstract class ParserCore(V, T, L)
      include CstParser

      getter? debug : Bool
      getter diagnostics : Array(Codespan::Reporting::Diagnostic)
      getter result : V?
      getter diagnostic_source : String?

      def initialize(@debug : Bool = false)
        @state_stack = [] of Int32
        @value_stack = [] of V
        @location_stack = [] of Location?
        @error_status = 0
        @in_error_state = false # Active error state to prevent cascading errors
        @diagnostics = [] of Codespan::Reporting::Diagnostic
        @diagnostic_source = nil
        @lookahead_buffer = [] of T
        @lookahead_pos = 0
        @result = nil.as(V?)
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
      abstract def reduce(rule : Int32, values : Array(V), locations : Array(Location?)) : V
      abstract def error_recovery? : Bool
      abstract def has_locations? : Bool

      protected def repair_supported?(_sym : Int32) : Bool
        true
      end

      protected def state_profile_for(_state : Int32) : TokenProfile?
        nil
      end

      # PSLR enables LAC by default; LALR/IELR subclasses must opt in.
      protected def lookahead_correction? : Bool
        false
      end

      # Rule action number of an intentional %on_error_reduce fallback for the
      # state (0 when the state has no error-reduction fallback).
      protected def on_error_reduce_rule(_state : Int32) : Int32
        0
      end

      # Get current lookahead token (for semantic predicates)
      # Returns nil if no lookahead available
      protected def lookahead_token : T?
        peek_token(1)
      end

      # Peek ahead N tokens (for semantic predicates)
      # Returns nil if not enough lookahead available
      protected def peek_token(n : Int32 = 1) : T?
        # Ensure we have enough tokens in buffer
        while @lookahead_buffer.size < @lookahead_pos + n
          # Fetch next token from lexer
          if lexer = @current_lexer
            token = next_lexer_token(lexer)
            @lookahead_buffer << token
          else
            return
          end
        end

        @lookahead_buffer[@lookahead_pos + n - 1] if @lookahead_pos + n - 1 < @lookahead_buffer.size
      end

      private def next_lexer_token(lexer : L) : T
        state = @state_stack.last? || 0
        if profile = state_profile_for(state)
          return lexer.next_token_for(profile) unless profile.empty?
        end
        lexer.next_token
      end

      # Consume lookahead token (advance buffer position)
      protected def consume_lookahead : T?
        return if @lookahead_pos >= @lookahead_buffer.size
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
      protected def on_predicate_failure(rule : Int32, message : String? = nil, token : T? = nil)
        @in_error_state = true
        error_msg = message || "semantic predicate failed"
        report_error(
          error_msg,
          token: token,
          label: message || "predicate failed"
        )
      end

      protected def value_stack
        @value_stack
      end

      protected def location_stack
        @location_stack
      end

      # Lookahead buffer for semantic predicates
      @lookahead_buffer : Array(T)
      @lookahead_pos : Int32
      @current_lexer : L?
      @lac_stack = [] of Int32

      protected property reduction_location : Location?
      protected property initial_location : Location? = Location.new(1, 1, 1, 1)

      protected def runtime_initial_action : Nil
      end

      protected def runtime_after_shift : Nil
      end

      protected def runtime_before_reduce(length : Int32) : Nil
      end

      protected def runtime_after_reduce(length : Int32) : Nil
      end

      protected def runtime_after_shift_error_token : Nil
      end

      protected def runtime_after_pop_stack(length : Int32) : Nil
      end

      # Analysis subclasses can bound side-effect-free LAC simulations. Normal
      # parsers leave this hook empty, like the reduction lifecycle hooks.
      protected def runtime_before_lac_step : Nil
      end

      private EMPTY_LOCATIONS = [] of Location?

      # Parse once and retain the outcome independently of later parser reuse.
      # Inference preserves generated subclasses' narrowed start-value types.
      def parse_result(lexer : L)
        status = parse(lexer)
        ParseResult.new(status, result, @diagnostics, @diagnostic_source)
      end

      # ameba:disable Metrics/CyclomaticComplexity
      def parse(lexer : L) : Int32
        reset_stacks
        reset_lookahead
        @current_lexer = lexer
        @diagnostic_source = lexer_diagnostic_source(lexer) || cst_data.try(&.source)
        runtime_initial_action
        state = 0
        lookahead = nil.as(T?)
        repair_tokens = nil.as(Array(T)?)
        repair_index = 0
        repair_backup = nil.as(T?)
        lac_recheck = false
        parser_action = :push_state
        next_state = nil.as(Int32?)
        rule = nil.as(Int32?)

        loop do
          case parser_action
          when :syntax_error
            token = lookahead || T.new(error_symbol)
            if @error_status == 0
              on_error(token, expected_tokens(state))
            end
            return 1 unless error_recovery?

            @in_error_state = true

            if lookahead && repair_tokens.nil?
              if (terms = compute_repair_terms(lookahead.sym)) && !terms.empty?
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
            @error_status = 3
            if recovered_state = enhanced_recover_from_error(token, lookahead)
              state = recovered_state
              @value_stack << nil
              @location_stack << token.location if has_locations?
              runtime_after_shift_error_token
              lookahead = nil if lookahead && lookahead.sym == error_symbol
              parser_action = :push_state
            else
              return 1
            end
          when :accept
            debug_print("accept")
            # The accept state is reached after the EOF token is shifted; the
            # start symbol's value sits immediately below that EOF value.
            @result = @value_stack.size >= 2 ? @value_stack[@value_stack.size - 2] : @value_stack.last?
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
            fetched_lookahead = false
            unless lookahead
              lookahead = consume_lookahead
              unless lookahead
                # Fetch token if buffer is empty
                lookahead = peek_token(1)
                @lookahead_pos += 1 if lookahead
              end
              fetched_lookahead = !lookahead.nil?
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
            action = nil.as(Int32?)
            if idx >= 0 && idx <= yylast && yycheck[idx] == token_sym
              action = yytable[idx]
            end

            if fetched_lookahead || lac_recheck
              lac_recheck = false
              if lookahead_correction? && @error_status == 0
                fallback_rule = action.nil? ? yydefact[state] : 0
                intentional = fallback_rule != 0 &&
                              on_error_reduce_rule(state) == fallback_rule
                if intentional
                  # The intentional reduction establishes recovery context before
                  # error reporting; re-check LAC on the resulting stack.
                  lac_recheck = true
                elsif !lac_accepts?(@state_stack, token_sym)
                  parser_action = :syntax_error
                  next
                end
              end
            end

            unless action
              parser_action = :yydefault
              next
            end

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
            runtime_after_shift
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
            rhs_locations = has_locations? ? @location_stack.last(rhs_length) : EMPTY_LOCATIONS
            runtime_before_reduce(rhs_length)
            @reduction_location = reduce_location(rule, rhs_locations) if has_locations?

            lhs_symbol = yyr1[rule]
            lhs_nterm = lhs_symbol - yyntokens

            value = reduce(rule, @value_stack, rhs_locations)

            # Check for predicate failure
            if predicate_rule?(rule)
              # Predicate rules should return boolean
              # If false, treat as syntax error
              if value == false || (value.responds_to?(:predicate_failed?) && value.predicate_failed?)
                on_predicate_failure(rule, nil, lookahead)
                parser_action = :syntax_error
                next
              end
              # For successful predicates, value should be nil or ignored
              value = nil
            end

            @state_stack.pop(rhs_length)
            state = @state_stack.last? || raise "state stack is empty after reduce"
            location = has_locations? ? @reduction_location : nil
            @value_stack.pop(rhs_length)
            @location_stack.pop(rhs_length) if has_locations?
            runtime_after_reduce(rhs_length)

            state = goto_state(state, lhs_nterm)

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

      def render_diagnostics(
        file_name : String = Diagnostics::DEFAULT_FILE_NAME,
        config : Codespan::Reporting::Term::Config = Codespan::Reporting::Term::Config.default,
      ) : String
        Diagnostics.render(@diagnostics, @diagnostic_source, file_name, config)
      end

      def emit_diagnostics(
        io : IO = STDOUT,
        file_name : String = Diagnostics::DEFAULT_FILE_NAME,
        config : Codespan::Reporting::Term::Config = Codespan::Reporting::Term::Config.default,
      ) : Nil
        Diagnostics.emit(io, @diagnostics, @diagnostic_source, file_name, config)
      end

      # Add a custom Codespan diagnostic from parser/action code. Returns the
      # stored diagnostic; byte ranges are exclusive and clamped to the source.
      def add_diagnostic(
        severity : Codespan::Reporting::Severity,
        message : String,
        *,
        code : String? = nil,
        label : String? = nil,
        note : String? = nil,
        notes : Array(String)? = nil,
        token : T? = nil,
        location : Location? = nil,
        byte_range : Range(Int32, Int32)? = nil,
      ) : Codespan::Reporting::Diagnostic
        diagnostic = build_diagnostic(
          severity,
          message,
          code: code,
          label: label,
          note: note,
          notes: notes,
          token: token,
          location: location,
          byte_range: byte_range
        )
        @diagnostics << diagnostic
        diagnostic
      end

      def report_error(
        message : String,
        *,
        code : String? = nil,
        label : String? = nil,
        note : String? = nil,
        notes : Array(String)? = nil,
        token : T? = nil,
        location : Location? = nil,
        byte_range : Range(Int32, Int32)? = nil,
      ) : Codespan::Reporting::Diagnostic
        add_diagnostic(
          Codespan::Reporting::Severity::Error,
          message,
          code: code,
          label: label,
          note: note,
          notes: notes,
          token: token,
          location: location,
          byte_range: byte_range
        )
      end

      private def build_diagnostic(
        severity : Codespan::Reporting::Severity,
        message : String,
        *,
        code : String? = nil,
        label : String? = nil,
        note : String? = nil,
        notes : Array(String)? = nil,
        token : T? = nil,
        location : Location? = nil,
        byte_range : Range(Int32, Int32)? = nil,
      ) : Codespan::Reporting::Diagnostic
        diagnostic = Codespan::Reporting::Diagnostic.new(severity)
        diagnostic = diagnostic.with_code(code) if code
        diagnostic = diagnostic.with_message(message)
        if range = diagnostic_label_range(token, location, byte_range)
          label_message = label || (token ? "unexpected #{token_name(token.sym)}" : message)
          diagnostic = diagnostic.with_label(
            Codespan::Reporting::Label.primary(Diagnostics::FILE_ID, range).with_message(label_message)
          )
        end
        diagnostic = diagnostic.with_note(note) if note
        if extra_notes = notes
          extra_notes.each do |item|
            diagnostic = diagnostic.with_note(item)
          end
        end
        diagnostic
      end

      private def diagnostic_label_range(
        token : T?,
        location : Location?,
        byte_range : Range(Int32, Int32)?,
      ) : Range(Int32, Int32)?
        source = @diagnostic_source
        return unless source

        if byte_range
          return clamp_diagnostic_range(byte_range, source)
        end
        if location
          if range = location.byte_range(source)
            return clamp_diagnostic_range(range, source)
          end
        end
        if token
          diagnostic_range(token, source)
        end
      end

      private def clamp_diagnostic_range(range : Range(Int32, Int32), source : String) : Range(Int32, Int32)
        start = range.begin.clamp(0, source.bytesize)
        ending = range.excludes_end? ? range.end : range.end + 1
        ending = ending.clamp(start, source.bytesize)
        start...ending
      end

      private def diagnostic_range(token : T, source : String) : Range(Int32, Int32)?
        range = if token.responds_to?(:byte_range)
                  token.byte_range
                end
        range ||= token.location.try(&.byte_range(source))
        range.try { |value| clamp_diagnostic_range(value, source) }
      end

      private def lexer_diagnostic_source(lexer : L) : String?
        if lexer.responds_to?(:diagnostic_source)
          lexer.diagnostic_source
        elsif lexer.responds_to?(:source)
          lexer.source
        end
      end

      protected def reduce_location(_rule : Int32, rhs_locations : Array(Location?))
        if rhs_locations.empty?
          previous = @location_stack.last? || initial_location
          return unless previous
          return Location.new(previous.last_line, previous.last_column, previous.last_line, previous.last_column)
        end
        Location.merge(rhs_locations.first?, rhs_locations.last?)
      end

      protected def on_error(_token : T)
      end

      protected def build_repair_token(sym : Int32) : T
        T.new(sym)
      end

      # Return an explicit table action without applying default reductions.
      private def table_action(state : Int32, token : Int32) : Int32?
        offset = yypact[state]
        return if offset == yypact_ninf

        index = offset + token
        return if index < 0 || index > yylast || yycheck[index] != token

        yytable[index]
      end

      private def goto_state(state : Int32, lhs_nterm : Int32) : Int32
        offset = yypgoto[lhs_nterm]
        return yydefgoto[lhs_nterm] if offset == yypact_ninf

        index = offset + state
        if index < 0 || index > yylast || yycheck[index] != state
          yydefgoto[lhs_nterm]
        else
          yytable[index]
        end
      end

      # -1 means shift/accept, 0 means syntax error, positive values are rules.
      private def lac_action_rule(state : Int32, token : Int32) : Int32
        offset = yypact[state]
        return yydefact[state] if offset == yypact_ninf

        index = offset + token
        if index >= 0 && index <= yylast && yycheck[index] == token
          action = yytable[index]
          return 0 if action == yytable_ninf
          return -1 if action > 0
          return -action if action < 0
        end
        yydefact[state]
      end

      # Purely syntactic exploratory parse for LAC (paper section 3.5.2). The
      # permanent state stack is copied into a reusable buffer; no semantic
      # actions, hooks, or lexer calls are performed.
      private def lac_accepts?(stack : Array(Int32), token : Int32) : Bool
        return false if stack.empty?

        scratch = @lac_stack
        scratch.clear
        scratch.concat(stack)

        loop do
          runtime_before_lac_step
          rule = lac_action_rule(scratch.last, token)
          return true if rule < 0
          return false if rule == 0

          rhs_length = yyr2[rule]
          return false if rhs_length > scratch.size
          scratch.pop(rhs_length) if rhs_length > 0
          previous = scratch.last?
          return false unless previous

          lhs_nterm = yyr1[rule] - yyntokens
          return false if lhs_nterm < 0 || lhs_nterm >= yydefgoto.size
          next_state = goto_state(previous, lhs_nterm)
          return false if next_state <= 0
          scratch << next_state
        end
      end

      private def recover_from_error(_token : T)
        # Pop states until an error-token shift is possible.
        loop do
          state = @state_stack.last?
          return unless state

          if action = table_action(state, error_symbol)
            return action if action > 0
          end

          popped = @state_stack.size > 1
          @state_stack.pop
          @value_stack.pop?
          @location_stack.pop? if has_locations?
          runtime_after_pop_stack(1) if popped
        end
      end

      # Enhanced error recovery with multiple strategies
      private def enhanced_recover_from_error(token : T, lookahead : T?) : Int32?
        # Strategy 1: Try basic recovery first
        if state = recover_from_error(token)
          return state
        end

        # Strategy 2: Try synchronization recovery
        if lookahead && lookahead.sym != eof_symbol
          current_state = @state_stack.last?
          if current_state
            if state = sync_recovery(current_state, lookahead)
              add_diagnostic(
                Codespan::Reporting::Severity::Error,
                "Synchronizing on token: #{token_name(lookahead.sym)}",
                token: lookahead
              )
              return state
            end
          end
        end

        # Strategy 3: If we have lookahead, try skipping it
        if lookahead && lookahead.sym != eof_symbol
          # Try to recover after skipping the problematic token
          # This simulates "advance input token" strategy
          add_diagnostic(
            Codespan::Reporting::Severity::Error,
            "Skipping unexpected token: #{token_name(lookahead.sym)}",
            token: lookahead
          )

          # Return current state (parser will consume lookahead as error)
          return @state_stack.last?
        end

        # Strategy 4: Provide helpful error message
        if current_state = @state_stack.last?
          follow_tokens = compute_follow_tokens(current_state)
          if !follow_tokens.empty?
            add_diagnostic(
              Codespan::Reporting::Severity::Error,
              "Expected one of: #{follow_tokens.join(", ")}",
              token: token
            )
          end
        end

        nil
      end

      # Compute tokens that can follow current state (simplified)
      private def compute_follow_tokens(state : Int32) : Array(String)
        tokens = [] of String
        yyntokens.times do |token|
          next if token == error_symbol || token == eof_symbol
          action = table_action(state, token)
          next unless action && action != yytable_ninf && action > 0
          tokens << token_name(token)
        end

        # Preserve the existing simplified nonterminal FOLLOW fallback.
        rule = yydefact[state]
        if rule > 0 && yyr1[rule] >= yyntokens && tokens.empty?
          tokens << "';'" << "'}'" << "')'"
        end

        tokens.uniq
      end

      # Enhanced recovery: try to synchronize on common tokens
      private def sync_recovery(current_state : Int32, lookahead : T?) : Int32?
        return unless lookahead

        # Try to find a state where we can shift the lookahead
        state_stack_copy = @state_stack.dup
        value_stack_copy = @value_stack.dup
        location_stack_copy = @location_stack.dup if has_locations?

        while !state_stack_copy.empty?
          state = state_stack_copy.last

          action = table_action(state, lookahead.sym)
          if action && action != yytable_ninf && action > 0
            @state_stack = state_stack_copy
            @value_stack = value_stack_copy
            if has_locations? && location_stack_copy
              @location_stack = location_stack_copy
            end
            return action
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
        if lookahead_correction?
          return expected_tokens_with_lac
        end

        tokens = [] of String

        offset = yypact[state]
        return tokens if offset == yypact_ninf

        limit = yyntokens
        token = 0
        while token < limit
          if token != error_symbol && token != eof_symbol
            idx = offset + token
            if idx >= 0 && idx <= yylast && yycheck[idx] == token && yytable[idx] != yytable_ninf && yytable[idx] != 0
              # This token is valid in current state
              tokens << token_name(token)
            end
          end
          token += 1
        end

        tokens
      end

      private def expected_tokens_with_lac : Array(String)
        tokens = [] of String
        yyntokens.times do |token|
          next if token == error_symbol
          next unless lac_accepts?(@state_stack, token)
          tokens << token_name(token)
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
        return unless error_recovery?

        max_repair = 3
        queue = [] of Tuple(Array(Int32), Array(Int32))
        queue << {@state_stack.dup, [] of Int32}

        until queue.empty?
          state_stack, terms = queue.shift
          state = state_stack.last?
          next unless state

          yyntokens.times do |token|
            next if token == error_symbol || terms.size >= max_repair
            next unless repair_supported?(token)
            next unless table_action(state, token)

            new_stack = state_stack.dup
            next unless process_repairs(new_stack, token)
            return terms if token == lookahead_sym
            queue << {new_stack, terms + [token]}
          end
        end

        nil
      end

      private def process_repairs(state_stack : Array(Int32), token : Int32) : Bool
        pending_token = token.as(Int32?)
        loop do
          state = state_stack.last? || return false
          if yypact[state] == yypact_ninf
            rule = yydefact[state]
            return false if rule == 0
          else
            return true unless pending_token
            if action = table_action(state, pending_token)
              return false if action == yytable_ninf
              if action > 0
                state_stack << action
                pending_token = nil
                next
              end
              rule = -action
            else
              rule = yydefact[state]
              return false if rule == 0
            end
          end
          return false unless reduce_state(state_stack, rule)
        end
      end

      private def reduce_state(state_stack : Array(Int32), rule : Int32) : Int32?
        rhs_length = yyr2[rule]
        rhs_length.times { state_stack.pop? }
        prev_state = state_stack.last?
        return unless prev_state

        lhs_symbol = yyr1[rule]
        lhs_nterm = lhs_symbol - yyntokens
        next_state = goto_state(prev_state, lhs_nterm)
        state_stack << next_state
        next_state
      end

      private def pop_values(count : Int32)
        return [] of V if count <= 0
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
        @in_error_state = false
        @diagnostics.clear
        @result = nil.as(V?)
        if has_locations?
          @initial_location = Location.new(1, 1, 1, 1)
          @reduction_location = nil
        end
      end

      # Check if parser is in active error state (no new errors should be reported)
      protected def in_error_state? : Bool
        @in_error_state
      end

      # Report syntax error using codespan diagnostics
      protected def on_error(token : T, expected_tokens : Array(String)?)
        return if in_error_state?

        on_error(token)
        message = "syntax error"
        if expected_tokens && !expected_tokens.empty?
          if expected_tokens.size == 1
            message = "syntax error, expected: #{expected_tokens.first}"
          else
            message = "syntax error, expected one of: #{expected_tokens.join(", ")}"
          end
        end

        add_diagnostic(
          Codespan::Reporting::Severity::Error,
          message,
          token: token,
          note: expected_tokens_note(expected_tokens)
        )
      end

      private def expected_tokens_note(expected_tokens : Array(String)?) : String?
        return if expected_tokens.nil? || expected_tokens.empty?
        if expected_tokens.size == 1
          "expected: #{expected_tokens.first}"
        else
          "expected one of: #{expected_tokens.join(", ")}"
        end
      end

      private def debug_print(message : String)
        return unless @debug
        STDERR.puts(message)
      end
    end

    # Existing primitive runtime API.
    abstract class Parser < ParserCore(Value, Token, Lexer)
    end

    # A nullable semantic channel whose token and lexer retain declared values.
    abstract class TypedParser(V) < ParserCore(V?, TypedToken(V), TypedLexer(V))
    end
  end
end
