require "ecr"
require "set"

module Lrama
  module Generator
    class Crystal
      struct Tables
        getter yypact : Array(Int32)
        getter yypgoto : Array(Int32)
        getter yydefact : Array(Int32)
        getter yydefgoto : Array(Int32)
        getter yytable : Array(Int32)
        getter yycheck : Array(Int32)
        getter yyr1 : Array(Int32)
        getter yyr2 : Array(Int32)
        getter yylast : Int32
        getter yypact_ninf : Int32
        getter yytable_ninf : Int32
        getter yyfinal : Int32
        getter error_symbol : Int32
        getter eof_symbol : Int32
        getter yyntokens : Int32
        getter state_token_profiles : Array(Array(Int32))
        getter scanner_accepts : ScannerAccepts?
        getter on_error_reduce_rules : Array(Int32)

        def initialize(
          @yypact : Array(Int32),
          @yypgoto : Array(Int32),
          @yydefact : Array(Int32),
          @yydefgoto : Array(Int32),
          @yytable : Array(Int32),
          @yycheck : Array(Int32),
          @yyr1 : Array(Int32),
          @yyr2 : Array(Int32),
          @yylast : Int32,
          @yypact_ninf : Int32,
          @yytable_ninf : Int32,
          @yyfinal : Int32,
          @error_symbol : Int32,
          @eof_symbol : Int32,
          @yyntokens : Int32,
          @state_token_profiles : Array(Array(Int32)) = [] of Array(Int32),
          @scanner_accepts : ScannerAccepts? = nil,
          @on_error_reduce_rules : Array(Int32) = [] of Int32,
        )
        end
      end

      def initialize(
        @grammar : Grammar,
        @tables : Tables,
        @class_name : String = "Parser",
        @error_recovery : Bool = false,
        @skeleton : String = "crystal/parser.ecr",
        @cst : Bool = false,
      )
      end

      def render(io : IO)
        if @skeleton.empty? || @skeleton == "crystal/parser.ecr" || @skeleton == "parser.ecr"
          ECR.embed "#{__DIR__}/templates/parser.ecr", io
          return
        end

        raise "Custom skeletons are not supported for Crystal output. Use --skeleton=crystal/parser.ecr."
      end

      PRIMITIVE_VALUE_TYPES = %w[Nil Bool Char Float32 Float64 Int32 Int64 String Symbol]

      private def declared_value_types : Array(String)
        @grammar.symbols.compact_map(&.tag).compact_map do |tag|
          type = crystal_value_tag(tag)
          next unless type
          next if primitive_value_type?(type)
          type
        end.uniq!.sort!
      end

      private def primitive_value_type?(type : String) : Bool
        type.split('|').all? do |part|
          name = part.strip
          name = name[0...-1] if name.ends_with?('?')
          PRIMITIVE_VALUE_TYPES.includes?(name)
        end
      end

      private def typed_values? : Bool
        !declared_value_types.empty?
      end

      private def semantic_value_type : String
        typed_values? ? "::#{@class_name}SemanticTypes::Value" : "Lrama::Runtime::Value"
      end

      private def semantic_token_type : String
        typed_values? ? "::#{@class_name}SemanticTypes::Token" : "Lrama::Runtime::Token"
      end

      private def semantic_lexer_type : String
        typed_values? ? "::#{@class_name}SemanticTypes::Lexer" : "Lrama::Runtime::Lexer"
      end

      private def runtime_parser_type : String
        typed_values? ? "Lrama::Runtime::TypedParser(#{semantic_value_type})" : "Lrama::Runtime::Parser"
      end

      # Helper method for ECR template
      private def runtime_hooks
        output = IO::Memory.new
        parameters = parse_param_decls.map { |param| param[:name] }
        {"after_shift" => @grammar.after_shift, "before_reduce" => @grammar.before_reduce,
         "after_reduce" => @grammar.after_reduce, "after_shift_error_token" => @grammar.after_shift_error_token,
         "after_pop_stack" => @grammar.after_pop_stack}.each do |hook, function|
          next unless function
          length = hook.in?({"before_reduce", "after_reduce", "after_pop_stack"})
          output.puts "  protected def runtime_#{hook}(#{length ? "length : Int32" : ""}) : Nil"
          arguments = length ? ["length"] + parameters : parameters
          output.puts "    #{function.s_value}(#{arguments.join(", ")})"
          output.puts "  end"
        end
        if code = @grammar.initial_action
          output.puts "  protected def runtime_initial_action : Nil"
          output.puts "    value = nil.as(#{semantic_value_type})"
          output.puts "    location = initial_location"
          output.puts translate_error_token(code.token_code)
          output.puts "    self.initial_location = location"
          output.puts "  end"
        end
        output.to_s
      end

      private def token_names : Hash(Int32, String)
        names = {} of Int32 => String
        @grammar.symbols.each do |sym|
          number = sym.number
          next unless number

          name = sym.display_name
          if name.starts_with?('"') && name.ends_with?('"') && name.size >= 2
            name = name[1...-1]
          end
          names[number] = name
        end
        names
      end

      private def reduce_case(rule : Grammar::Rule, rule_id : Int32)
        if native = rule.native_action
          return native_reduce_case(rule, rule_id, native)
        end

        output = IO::Memory.new
        output.puts "    when #{rule_id}"
        output.puts "      #{rule_comment(rule)}"
        if position = rule.position_in_original_rule_rhs
          output.puts "      stack_base = values.size - #{position}"
        end
        output.puts "      result = #{default_result(rule)}"
        if code = rule.token_code
          output.puts "      location = reduce_location(rule, locations)" if needs_lhs_location?(code)
          translated = translate_action(rule, code)
          if code.native?
            output.puts Lrama::NativeCode.indent(translated, "      ", locals: code.native_locals)
          else
            translated.each_line do |line|
              output.puts(line.empty? ? "" : "      #{line.rstrip}")
            end
          end
          output.puts "      self.reduction_location = location" if needs_lhs_location?(code)
        end
        output.puts "      result"
        output.to_s
      end

      private def native_reduce_case(rule : Grammar::Rule, rule_id : Int32, native : Grammar::NativeAction)
        output = IO::Memory.new
        output.puts "    when #{rule_id}"
        output.puts "      #{rule_comment(rule)}"
        if native.uses_span? || !native.location_bindings.empty?
          output.puts "      __span = reduce_location(rule, locations)"
        end
        native.bindings.each do |binding|
          output.puts "      #{binding.name} = value_stack[stack_base + #{binding.slot - 1}].as(#{binding.type})"
        end
        native.location_bindings.each do |binding|
          output.puts "      __loc_#{binding.name} = location_stack[stack_base + #{binding.slot - 1}]"
        end
        output.puts "      result = begin"
        output.puts Lrama::NativeCode.indent(native.code, "        ", locals: native.bindings.map(&.name))
        output.puts "      end"
        output.puts "      result"
        output.to_s
      end

      private def rule_comment(rule : Grammar::Rule) : String
        if line = rule.lineno
          "# #{rule.display_name} (line #{line})"
        else
          "# #{rule.display_name}"
        end
      end

      private def needs_lhs_location?(code : Lexer::Token::UserCode)
        code.references.any? { |ref| ref.type == :at && ref.name == "$" }
      end

      private def default_result(rule : Grammar::Rule)
        rule.rhs!.empty? ? "nil" : "value_stack[stack_base + 0]?"
      end

      private def translate_action(rule : Grammar::Rule, code : Lexer::Token::UserCode)
        translated = code.s_value.dup
        code.references.reverse_each do |ref|
          translated = replace_reference(translated, rule, ref)
        end
        translated
      end

      private def translate_error_token(code : Lexer::Token::UserCode)
        translated = code.s_value.dup
        code.references.reverse_each do |ref|
          translated = replace_error_token_reference(translated, ref)
        end
        translated
      end

      private def replace_reference(code : String, rule : Grammar::Rule, ref : Grammar::Reference)
        start = ref.first_column
        finish = ref.last_column
        if wrapper = explicit_cast_wrapper(code, start, finish)
          open_index, cast_suffix, end_index = wrapper
          replacement = reference_to_crystal(rule, ref, skip_inferred_cast: true)
          head = open_index > 0 ? (code[0, open_index]? || "") : ""
          tail = code[end_index..]? || ""
          return "#{head}#{replacement}#{cast_suffix}#{tail}"
        end
        replacement = reference_to_crystal(rule, ref)
        head = start > 0 ? (code[0, start]? || "") : ""
        tail = code[finish..]? || ""
        "#{head}#{replacement}#{tail}"
      end

      # Detects the lowering prelude form `($n).as(Type)` and returns the
      # wrapper span so the generated action can emit `value.as(Type)` directly.
      private def explicit_cast_wrapper(code : String, start : Int32, finish : Int32) : Tuple(Int32, String, Int32)?
        return if start <= 0
        return unless code[start - 1, 1] == "("
        tail = code[finish..]? || ""
        return unless tail.starts_with?(").as(") || tail.starts_with?(").as?(")
        depth = 0
        index = 1
        while index < tail.size
          char = tail[index]
          if char == '('
            depth += 1
          elsif char == ')'
            depth -= 1
            if depth == 0
              cast_suffix = tail[1..index]
              return {start - 1, cast_suffix, finish + index + 1}
            end
          end
          index += 1
        end
        nil
      end

      private def replace_error_token_reference(code : String, ref : Grammar::Reference)
        start = ref.first_column
        finish = ref.last_column
        replacement = error_token_reference_to_crystal(ref)
        head = start > 0 ? (code[0, start]? || "") : ""
        tail = code[finish..]? || ""
        "#{head}#{replacement}#{tail}"
      end

      # ameba:disable Metrics/CyclomaticComplexity
      private def reference_to_crystal(
        rule : Grammar::Rule,
        ref : Grammar::Reference,
        skip_inferred_cast : Bool = false,
      )
        case
        when ref.type == :dollar && ref.name == "$"
          "result"
        when ref.type == :at && ref.name == "$"
          "location"
        when ref.type == :index && ref.name == "$"
          raise "$:$ is not supported"
        when ref.type == :dollar
          index = ref.index || raise "Reference index missing. #{ref}"
          value = "value_stack[stack_base + #{index - 1}]"
          if tag = ref.ex_tag
            "#{value}.as(#{tag.as(Lexer::Token::Tag).member})"
          elsif !skip_inferred_cast && (cast = inferred_cast(rule, index))
            "#{value}#{cast}"
          else
            value
          end
        when ref.type == :at
          index = ref.index || raise "Reference index missing. #{ref}"
          "location_stack[stack_base + #{index - 1}]"
        when ref.type == :index
          index = ref.index || raise "Reference index missing. #{ref}"
          position_in_rhs = rule.position_in_original_rule_rhs || rule.rhs!.size
          (index - position_in_rhs - 1).to_s
        else
          raise "Unexpected. #{self}, #{ref}"
        end
      end

      private def crystal_value_tag(tag : Lexer::Token::Tag?) : String?
        return unless tag
        member = tag.member
        return member if /\A[A-Z][A-Za-z0-9_]*(?:[A-Za-z0-9_(),?\s\[\]\|:]*)\z/.matches?(member)
        nil
      end

      private def inferred_cast(rule : Grammar::Rule, index : Int32) : String?
        return unless index > 0
        rhs = (original = rule.original_rule) ? original.rhs : rule.rhs
        return unless rhs
        symbol = rhs[index - 1]?
        return unless symbol
        member = crystal_value_tag(symbol.tag)
        return unless member
        if member.ends_with?('?') || symbol.nullable != true
          ".as(#{member})"
        else
          ".as?(#{member})"
        end
      end

      private def start_result_type : String?
        accept_rule = @grammar.rules.find { |rule| rule.lhs.try(&.accept_symbol?) } || @grammar.rules.find(&.initial_rule?)
        return unless accept_rule
        start_symbol = accept_rule.rhs.try(&.first?)
        return unless start_symbol
        crystal_value_tag(start_symbol.tag)
      end

      private def generated_require_path : String?
        return unless @grammar.define.has_key?("native.require")
        raw = @grammar.define["native.require"]
        return "lrama/runtime" if raw.nil?
        value = raw.strip
        case value.downcase
        when "", "0", "false", "no", "off", "nil"
          nil
        when "1", "true", "yes", "on"
          "lrama/runtime"
        else
          if value.starts_with?('"') && value.ends_with?('"') && value.size >= 2
            value[1...-1].gsub(/\\"/, "\"").gsub(/\\\\/, "\\")
          else
            value
          end
        end
      end

      private def error_token_reference_to_crystal(ref : Grammar::Reference)
        case
        when ref.type == :dollar && ref.name == "$"
          "value"
        when ref.type == :at && ref.name == "$"
          "location"
        when ref.type == :index && ref.name == "$"
          raise "$:$ is not supported in %error-token"
        when ref.type == :dollar
          raise "$#{ref.value} is not supported in %error-token"
        when ref.type == :at
          raise "@#{ref.value} is not supported in %error-token"
        when ref.type == :index
          raise "$:#{ref.value} is not supported in %error-token"
        else
          raise "Unexpected. #{self}, #{ref}"
        end
      end

      # ameba:enable Metrics/CyclomaticComplexity

      private def format_array(values : Array(Int32))
        return "[] of Int32" if values.empty?
        chunks = values.each_slice(12).map(&.join(", ")).to_a
        if chunks.size == 1
          "[#{chunks.first}]"
        else
          "[\n    #{chunks.join(",\n    ")}\n  ]"
        end
      end

      private def lexer_tables
        spec = @grammar.lexer_spec
        return unless spec
        @lexer_tables ||= LexerBuilder.new(spec).build
      end

      private def lexer_rules
        @grammar.lexer_spec.try(&.rules) || [] of LexerSpec::Rule
      end

      private def lexer_keywords
        @grammar.lexer_spec.try(&.keywords) || [] of String
      end

      private def lexer_keywords_case_insensitive?
        @grammar.lexer_spec.try(&.keywords_case_insensitive?) || false
      end

      private def lexer_states
        @grammar.lexer_spec.try(&.states) || ["INITIAL"]
      end

      private def unsafe_repair_symbols : Array(Int32)
        @grammar.terms.compact_map do |sym|
          number = sym.number
          next unless number
          next if sym.eof_symbol? || sym.error_symbol? || sym.undef_symbol?
          next if sym.error_token
          member = crystal_value_tag(sym.tag)
          next unless member
          number unless primitive_value_type?(member)
        end.sort!
      end

      private def error_token_cases
        cases = [] of String
        @grammar.symbols.each do |sym|
          next unless error_token = sym.error_token
          output = IO::Memory.new
          output.puts "    when #{sym.enum_name}"
          output.puts "      value = nil"
          output.puts "      location = nil"
          translated = translate_error_token(error_token.token_code)
          translated.each_line do |line|
            line = line.rstrip
            if line.empty?
              output.puts
            else
              output.puts "      #{line}"
            end
          end
          output.puts "      return #{semantic_token_type}.new(sym, value, location)"
          cases << output.to_s
        end
        cases
      end

      PARSER_PARAM_RESERVED_NAMES = %w[debug state_stack value_stack location_stack error_status in_error_state diagnostics diagnostic_source report_error add_diagnostic render_diagnostics emit_diagnostics lookahead_buffer lookahead_pos current_lexer cst_data cst_markers cst_stack initial_location reduction_location runtime_initial_action runtime_after_shift runtime_before_reduce runtime_after_reduce runtime_after_shift_error_token runtime_after_pop_stack]
      LEXER_PARAM_RESERVED_NAMES  = %w[input index bytes length state logos_lexer location_index line column]
      PARAM_KEYWORDS              = %w[_ abstract alias alignof annotation as asm begin break case class def do else elsif end ensure enum extend false for fun if in include instance_alignof instance_sizeof lib macro module next nil of offsetof out pointerof private protected require rescue return select self sizeof struct super then true type typeof uninitialized union unless until verbatim when while with yield]

      private def parse_param_decls
        build_param_decls(@grammar.parse_params, "%parse-param", PARSER_PARAM_RESERVED_NAMES)
      end

      private def lex_param_decls
        build_param_decls(@grammar.lex_params, "%lex-param", LEXER_PARAM_RESERVED_NAMES)
      end

      private def build_param_decls(params : Array(String), label : String, reserved_names : Array(String))
        names = Set(String).new
        params.compact_map do |param|
          declaration = build_param_decl(param, label)
          next unless declaration
          name = declaration[:name]
          if reserved_names.includes?(name) || PARAM_KEYWORDS.includes?(name)
            raise ArgumentError.new("Reserved #{label} name: #{name}.")
          end
          raise ArgumentError.new("Duplicate #{label} name: #{name}.") unless names.add?(name)
          declaration
        end
      end

      private def build_param_decl(param : String, label : String)
        stripped = param.strip
        return if stripped.empty?

        match = stripped.match(/\A([a-z_]\w*)\s*:\s*(.+)\z/)
        raise ArgumentError.new("Invalid #{label} format. Expected \"name : Type\".") unless match

        {name: match[1], type: match[2].strip}
      end

      private def lexer_row_dedup
        tables = lexer_tables
        return [] of NamedTuple(rows: Array(Array(Int32)), map: Array(Int32)) unless tables
        tables.tables.map do |table|
          dedup_rows(table.transitions)
        end
      end

      private def lexer_row_maps
        tables = lexer_tables
        return [] of Array(Int32) unless tables
        return lexer_row_dedup.map { |entry| entry[:map] } if use_row_dedup?
        Array.new(tables.tables.size) { [] of Int32 }
      end

      private def lexer_tables_flat
        tables = lexer_tables
        return [] of Array(Int32) unless tables
        return lexer_row_dedup.map { |entry| flatten_table(entry[:rows]) } if use_row_dedup?
        tables.tables.map { |table| flatten_table(table.transitions) }
      end

      private def format_2d_array(values : Array(Array(Int32)))
        return "[] of Array(Int32)" if values.empty?
        rows = values.map do |row|
          format_array(row)
        end
        "[\n    #{rows.join(",\n    ")}\n  ]"
      end

      private def format_tables(values : Array(Array(Array(Int32))))
        return "[] of Array(Array(Int32))" if values.empty?
        tables = values.map do |table|
          format_2d_array(table)
        end
        "[\n    #{tables.join(",\n    ")}\n  ]"
      end

      private def format_flat_tables(values : Array(Array(Int32)))
        return "[] of Array(Int32)" if values.empty?
        tables = values.map { |table| format_array(table) }
        "[\n    #{tables.join(",\n    ")}\n  ]"
      end

      private def format_array_of_arrays(values : Array(Array(Int32)))
        return "[] of Array(Int32)" if values.empty?
        rows = values.map { |row| format_array(row) }
        "[\n    #{rows.join(",\n    ")}\n  ]"
      end

      private def format_3d_array(values : Array(Array(Array(Int32))))
        return "[] of Array(Array(Int32))" if values.empty?
        rows = values.map { |value| format_2d_array(value) }
        "[\n    #{rows.join(",\n    ")}\n  ]"
      end

      private def scanner_accept_rows : Array(Array(Array(Int32)))
        accepts = @tables.scanner_accepts
        return [] of Array(Array(Int32)) unless accepts
        Array.new(@tables.yypact.size) do |state_id|
          lexer_states.map { |lexer_state| accepts.rule_row(state_id, lexer_state) }
        end
      end

      private def scanner_fallback_rows : Array(Array(Int32))
        accepts = @tables.scanner_accepts
        return [] of Array(Int32) unless accepts
        lexer_states.map { |lexer_state| accepts.rule_fallback(lexer_state) }
      end

      private def scanner_fallback_profile_accepts : Array(Array(Array(Int32)))
        accepts = @tables.scanner_accepts
        return [] of Array(Array(Int32)) unless accepts
        lexer_states.map { |lexer_state| accepts.fallback_profile_accepts(lexer_state) }
      end

      private def scanner_fallback_profile_nexts : Array(Array(Array(Int32)))
        accepts = @tables.scanner_accepts
        return [] of Array(Array(Int32)) unless accepts
        lexer_states.map { |lexer_state| accepts.fallback_profile_nexts(lexer_state) }
      end

      private def flatten_table(rows : Array(Array(Int32)))
        rows.flat_map { |row| row }
      end

      private def dedup_rows(rows : Array(Array(Int32)))
        unique = [] of Array(Int32)
        map = [] of Int32
        index = {} of Array(Int32) => Int32
        rows.each do |row|
          if existing = index[row]?
            map << existing
            next
          end
          new_index = unique.size
          unique << row
          index[row] = new_index
          map << new_index
        end
        if unique.size == rows.size
          return {rows: rows, map: [] of Int32}
        end
        {rows: unique, map: map}
      end

      private def value_kind_index(kind : LexerSpec::ValueKind)
        case kind
        when LexerSpec::ValueKind::None
          0
        when LexerSpec::ValueKind::Int
          1
        when LexerSpec::ValueKind::Float
          2
        when LexerSpec::ValueKind::String
          3
        else
          return 4 if kind == LexerSpec::ValueKind::Symbol
          5
        end
      end

      private def logos_generated_supported?
        states = lexer_states
        return false unless states.size == 1 && states.first? == "INITIAL"
        lexer_rules.all? { |rule| rule.states.size == 1 && rule.states.first? == "INITIAL" }
      end

      private def lexer_rule_literal?(rule : LexerSpec::Rule)
        rule.literal?
      end

      private def lexer_converters
        lexer_rules.each_with_index.compact_map do |rule, index|
          code = rule.converter_code
          next unless code
          {index: index, param: rule.converter_param || "text", code: code}
        end
      end

      private def lexer_rule_pattern_expr(rule : LexerSpec::Rule)
        pattern = rule.pattern_source
        return pattern if lexer_rule_literal?(rule)
        pattern.inspect
      end

      private def lexer_precedence_tables
        count = lexer_rules.size
        identity = Array.new(count * count, 0)
        length = Array.new(count * count, 0)
        spec = @grammar.lexer_spec
        return {identity, length} unless spec
        indices = {} of String => Int32
        lexer_rules.each_with_index do |rule, index|
          if name = rule.name
            indices[name] ||= index
          end
        end
        spec.lexical_precedences.each do |entry|
          left = indices[entry.left]?
          right = indices[entry.right]?
          next unless left && right
          if entry.identity?
            identity[right * count + left] = 1
            identity[left * count + right] = -1
          end
          case entry.length_mode
          when :shortest
            length[left * count + right] = 1
            length[right * count + left] = 1
          when :right
            length[right * count + left] = 2
            length[left * count + right] = -2
          end
        end
        {identity, length}
      end

      private def logos_rule_def_lines
        lines = [] of String
        lexer_rules.each_with_index do |rule, index|
          directive = if rule.skip?
                        lexer_rule_literal?(rule) ? "skip_token" : "skip_regex"
                      else
                        lexer_rule_literal?(rule) ? "token" : "regex"
                      end
          # Lrama resolves equal-length matches by source rule order, including
          # skip rules. Override Logos's pattern-derived default priorities.
          priority = lexer_rules.size - index
          lines << "  #{directive} #{lexer_rule_pattern_expr(rule)}, :R#{index}, priority: #{priority}"
        end
        lines.join("\n")
      end

      private def logos_rule_case_lines
        lines = [] of String
        lexer_rules.each_with_index do |_, index|
          lines << "    when .r#{index}?\n      #{index}"
        end
        lines.join("\n")
      end

      private def keyword_case_lines
        keywords = lexer_keywords
        return "" if keywords.empty?
        keywords.map do |name|
          key = lexer_keywords_case_insensitive? ? name.upcase : name
          "    return #{@class_name}::YYSYMBOL_#{name} if keyword_match?(start, length, \"#{key}\")"
        end.join("\n")
      end

      private def keyword_map_lines
        keywords = lexer_keywords
        return "" if keywords.empty?
        keywords.map do |name|
          key = lexer_keywords_case_insensitive? ? name.upcase : name
          "\"#{key}\" => #{@class_name}::YYSYMBOL_#{name}"
        end.join(", ")
      end

      private def keyword_trie_children
        return [] of Array(Int32) unless use_keyword_trie?
        trie = keyword_trie
        return [] of Array(Int32) unless trie
        trie[:children]
      end

      private def keyword_trie_tokens
        return [] of Int32 unless use_keyword_trie?
        trie = keyword_trie
        return [] of Int32 unless trie
        trie[:tokens]
      end

      private def keyword_trie
        keywords = lexer_keywords
        return if keywords.empty?
        nodes = [] of Hash(UInt8, Int32)
        tokens = [] of Int32
        nodes << {} of UInt8 => Int32
        tokens << -1

        keywords.each do |name|
          key = lexer_keywords_case_insensitive? ? name.upcase : name
          bytes = key.to_slice
          node = 0
          bytes.each do |byte|
            child = nodes[node][byte]?
            unless child
              child = nodes.size
              nodes[node][byte] = child
              nodes << {} of UInt8 => Int32
              tokens << -1
            end
            node = child
          end
          tokens[node] = keyword_token_id(name)
        end

        children = nodes.map do |entries|
          entries.to_a.sort_by { |entry| entry[0] }.flat_map { |byte, child| [byte.to_i, child] }
        end

        {
          children: children,
          tokens:   tokens,
        }
      end

      private def keyword_token_id(name : String)
        symbol = @grammar.find_symbol_by_s_value!(name)
        symbol.number || 0
      end

      private def use_keyword_trie?
        default_value = false
        define_bool("lexer.keyword_trie", default_value)
      end

      private def use_row_dedup?
        default_value = false
        define_bool("lexer.row_dedup", default_value)
      end

      private def lexer_error_token?
        define_bool("lexer.error_token", false)
      end

      private def define_bool(key : String, default_value : Bool)
        value = @grammar.define[key]?
        return default_value unless value
        case value.downcase
        when "1", "true", "yes", "on"
          true
        when "0", "false", "no", "off"
          false
        else
          default_value
        end
      end

      private def lac_enabled? : Bool
        return true if @grammar.pslr_defined?
        value = @grammar.define["parse.lac"]?
        return false unless value
        case value.strip.downcase
        when "full", "1", "true", "yes", "on"
          true
        else
          false
        end
      end

      private def state_const_name(name : String)
        sanitized = name.gsub(/[^A-Za-z0-9]/, "_")
        sanitized.upcase
      end
    end
  end
end
