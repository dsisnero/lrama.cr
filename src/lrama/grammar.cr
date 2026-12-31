require "set"
require "./bitmap"
require "./grammar/node"
require "./grammar/evaluation"
require "./grammar/binding"
require "./grammar/counter"
require "./grammar/auxiliary"
require "./grammar/code"
require "./grammar/precedence"
require "./grammar/printer"
require "./grammar/destructor"
require "./grammar/error_token"
require "./grammar/inline"
require "./grammar/parameterized"
require "./grammar/rule"
require "./grammar/rule_builder"
require "./grammar/type"
require "./grammar/union"
require "./grammar/symbol"
require "./grammar/symbols"

module Lrama
  class Grammar
    property nodes : Array(Node::Base) = [] of Node::Base
    getter lex_params = [] of String
    getter parse_params = [] of String

    @start_nterm : Lexer::Token::Base?
    @eof_symbol : Grammar::Symbol?
    @error_symbol : Grammar::Symbol?
    @undef_symbol : Grammar::Symbol?
    @accept_symbol : Grammar::Symbol?
    property? required : Bool
    property define : Hash(String?, String?)
    property expect : Int32?
    property? no_stdlib : Bool
    property? locations : Bool
    property types : Array(Type)
    getter precedences : Array(Precedence)
    property initial_action : Code::InitialActionCode?
    getter percent_codes : Array(PercentCode)
    property printers : Array(Printer)
    getter destructors : Array(Destructor)
    property error_tokens : Array(ErrorToken)
    getter symbols_resolver : Grammar::Symbols::Resolver
    getter parameterized_resolver : Grammar::Parameterized::Resolver
    property rule_builders : Array(Grammar::RuleBuilder)
    property rules : Array(Grammar::Rule)
    property after_shift : Lexer::Token::Base?
    property before_reduce : Lexer::Token::Base?
    property after_reduce : Lexer::Token::Base?
    property after_shift_error_token : Lexer::Token::Base?
    property after_pop_stack : Lexer::Token::Base?
    property lexer_spec : LexerSpec?
    getter aux : Grammar::Auxiliary
    property union : Grammar::Union?
    property sym_to_rules : Hash(Int32, Array(Grammar::Rule))
    getter rule_counter : Grammar::Counter
    getter midrule_action_counter : Grammar::Counter
    getter eof_symbol : Grammar::Symbol?
    getter error_symbol : Grammar::Symbol?
    getter undef_symbol : Grammar::Symbol?
    getter accept_symbol : Grammar::Symbol?

    def initialize
      @required = false
      @define = {} of String? => String?
      @expect = nil
      @no_stdlib = false
      @locations = false
      @types = [] of Type
      @precedences = [] of Precedence
      @start_nterm = nil
      @initial_action = nil
      @percent_codes = [] of PercentCode
      @printers = [] of Printer
      @destructors = [] of Destructor
      @error_tokens = [] of ErrorToken
      @symbols_resolver = Grammar::Symbols::Resolver.new
      @parameterized_resolver = Grammar::Parameterized::Resolver.new
      @rule_builders = [] of Grammar::RuleBuilder
      @rules = [] of Grammar::Rule
      @after_shift = nil
      @before_reduce = nil
      @after_reduce = nil
      @after_shift_error_token = nil
      @after_pop_stack = nil
      @lexer_spec = nil
      @aux = Grammar::Auxiliary.new
      @union = nil
      @sym_to_rules = {} of Int32 => Array(Grammar::Rule)
      @rule_counter = Grammar::Counter.new(0)
      @midrule_action_counter = Grammar::Counter.new(1)
      @eof_symbol = nil
      @error_symbol = nil
      @undef_symbol = nil
      @accept_symbol = nil
      append_special_symbols
    end

    # Native raw-token view backed by the canonical union wrapper.
    def union_code : Lexer::Token::UserCode?
      union.try(&.code.token_code)
    end

    def union_code=(token : Lexer::Token::UserCode?)
      self.union = token ? Union.new(Code::NoReferenceCode.new(:union, token), token.line) : nil
    end

    def initial_action=(token : Lexer::Token::UserCode)
      self.initial_action = Code::InitialActionCode.new(:initial_action, token)
    end

    def set_union(code : Code::NoReferenceCode, lineno : Int32) : Union
      value = Union.new(code, lineno)
      @union = value
      value
    end

    # Native root readers and source writers share the canonical auxiliary data.
    def prologue : String?
      @aux.prologue
    end

    def prologue=(value : String?) : String?
      @aux.prologue = value
    end

    def prologue_first_lineno : Int32?
      @aux.prologue_first_lineno
    end

    def prologue_first_lineno=(value : Int32?) : Int32?
      @aux.prologue_first_lineno = value
    end

    def epilogue : String?
      @aux.epilogue
    end

    def epilogue=(value : String?) : String?
      @aux.epilogue = value
    end

    def epilogue_first_lineno : Int32?
      @aux.epilogue_first_lineno
    end

    def epilogue_first_lineno=(value : Int32?) : Int32?
      @aux.epilogue_first_lineno = value
    end

    def add_percent_code(id : Lexer::Token::Base, code : Lexer::Token::UserCode) : Array(PercentCode)
      percent_codes << PercentCode.new(id.text_value, code.s_value)
    end

    def add_printer(ident_or_tags : Array(Lexer::Token::Base), token_code : Lexer::Token::UserCode, lineno : Int32) : Array(Printer)
      @printers << Printer.new(ident_or_tags, token_code, lineno)
    end

    def add_destructor(ident_or_tags : Array(Lexer::Token::Base), token_code : Lexer::Token::UserCode, lineno : Int32) : Array(Destructor)
      @destructors << Destructor.new(ident_or_tags, token_code, lineno)
    end

    def add_error_token(ident_or_tags : Array(Lexer::Token::Base), token_code : Lexer::Token::UserCode, lineno : Int32) : Array(ErrorToken)
      @error_tokens << ErrorToken.new(ident_or_tags, token_code, lineno)
    end

    # Source-compatible bare readers retain native predicate/setter APIs.
    def locations : Bool
      @locations
    end

    def required : Bool
      @required
    end

    def no_stdlib : Bool
      @no_stdlib
    end

    def parameterized_rules : Array(Parameterized::Rule)
      @parameterized_resolver.rules
    end

    def add_parameterized_rule(rule : Parameterized::Rule) : Array(Parameterized::Rule)
      @parameterized_resolver.add_rule(rule)
    end

    def add_rule_builder(builder : Grammar::RuleBuilder)
      @rule_builders << builder
    end

    def create_rule_builder(rule_counter : Grammar::Counter, midrule_action_counter : Grammar::Counter)
      RuleBuilder.new(rule_counter, midrule_action_counter, @parameterized_resolver)
    end

    def start_symbol : String?
      @start_nterm.try(&.text_value)
    end

    # Keep the upstream API name; duplicate directives are rejected.
    # ameba:disable Naming/AccessorMethodName
    def set_start_nterm(id : Lexer::Token::Base)
      if start = @start_nterm
        raise "Start non-terminal is already set to #{start.s_value} (line: #{start.first_line}). Cannot set to #{id.s_value} (line: #{id.first_line})."
      end
      @start_nterm = id
    end

    def add_type(id : Grammar::Symbol::Id | Lexer::Token::Base, tag : Lexer::Token::Tag?)
      location = id.is_a?(Grammar::Symbol::Id) ? nil : id.location
      id = id.is_a?(Grammar::Symbol::Id) ? id : Grammar::Symbol::Id.from_token(id)
      @types << Type.new(id: id, tag: tag, location: location)
    end

    def add_left(sym : Grammar::Symbol, precedence : Int32, lineno : Int32)
      set_precedence(sym, Precedence.new(type: :left, symbol: sym, precedence: precedence, lineno: lineno))
    end

    def add_right(sym : Grammar::Symbol, precedence : Int32, lineno : Int32)
      set_precedence(sym, Precedence.new(type: :right, symbol: sym, precedence: precedence, lineno: lineno))
    end

    def add_precedence(sym : Grammar::Symbol, precedence : Int32, lineno : Int32)
      set_precedence(sym, Precedence.new(type: :precedence, symbol: sym, precedence: precedence, lineno: lineno))
    end

    def add_nonassoc(sym : Grammar::Symbol, precedence : Int32, lineno : Int32)
      set_precedence(sym, Precedence.new(type: :nonassoc, symbol: sym, precedence: precedence, lineno: lineno))
    end

    private def set_precedence(sym : Grammar::Symbol, precedence : Precedence)
      sym.precedence = precedence
      @precedences << precedence
    end

    def tokens_for(section : ::Symbol)
      nodes.select(Node::NativeToken).select { |node| node.section == section }.map(&.token)
    end

    def declarations_tokens
      tokens_for(:declarations)
    end

    def rules_tokens
      tokens_for(:rules)
    end

    def epilogue_tokens
      tokens_for(:epilogue)
    end

    def token_declarations
      nodes.select(Node::TokenDecl).flat_map(&.tokens)
    end

    def type_declarations
      nodes.select(Node::TypeDecl)
    end

    def nterm_declarations
      nodes.select(Node::NtermDecl)
    end

    def precedence_declarations
      nodes.select(Node::PrecedenceDecl)
    end

    def lex_param
      lex_params.last?
    end

    def parse_param
      parse_params.last?
    end

    def symbols
      symbols_resolver.symbols
    end

    def nterms
      symbols_resolver.nterms
    end

    def terms
      symbols_resolver.terms
    end

    def add_nterm(id : Grammar::Symbol::Id | Lexer::Token::Base, alias_name : String? = nil, tag : Lexer::Token::Tag? = nil, *, location : Lexer::Location? = nil)
      symbols_resolver.add_nterm(id, alias_name, tag, location: location)
    end

    def add_term(
      id : Grammar::Symbol::Id | Lexer::Token::Base,
      alias_name : String? = nil,
      tag : Lexer::Token::Tag? = nil,
      token_id : Int32? = nil,
      replace : Bool = false,
      *,
      location : Lexer::Location? = nil,
    )
      symbols_resolver.add_term(id, alias_name, tag, token_id, replace, location: location)
    end

    def find_term_by_s_value(s_value : String)
      symbols_resolver.find_term_by_s_value(s_value)
    end

    def find_symbol_by_s_value!(s_value : String)
      symbols_resolver.find_symbol_by_s_value!(s_value)
    end

    def find_symbol_by_id!(id : Grammar::Symbol::Id | Lexer::Token::Base, *, location : Lexer::Location? = nil)
      symbols_resolver.find_symbol_by_id!(id, location: location)
    end

    def find_symbol_by_number!(number : Int32)
      symbols_resolver.find_symbol_by_number!(number)
    end

    def token_to_symbol(token : Lexer::Token::Base)
      symbols_resolver.token_to_symbol(token)
    end

    def fill_symbol_number
      symbols_resolver.fill_symbol_number
    end

    def sort_symbols_by_number!
      symbols_resolver.sort_by_number!
    end

    def append_special_symbols
      term = add_term(
        Grammar::Symbol::Id.new(name: "YYEOF", kind: :ident),
        "\"end of file\"",
        nil,
        0
      )
      term.number = 0
      term.eof_symbol = true
      @eof_symbol = term

      term = add_term(
        Grammar::Symbol::Id.new(name: "YYerror", kind: :ident),
        "error"
      )
      term.number = 1
      term.error_symbol = true
      @error_symbol = term

      term = add_term(
        Grammar::Symbol::Id.new(name: "YYUNDEF", kind: :ident),
        "\"invalid token\""
      )
      term.number = 2
      term.undef_symbol = true
      @undef_symbol = term

      term = add_nterm(Grammar::Symbol::Id.new(name: "$accept", kind: :ident))
      term.accept_symbol = true
      @accept_symbol = term
    end

    def eof_symbol!
      @eof_symbol || raise "EOF symbol not initialized"
    end

    def error_symbol!
      @error_symbol || raise "Error symbol not initialized"
    end

    def undef_symbol!
      @undef_symbol || raise "Undefined symbol not initialized"
    end

    def accept_symbol!
      @accept_symbol || raise "Accept symbol not initialized"
    end

    def resolve_inline_rules
      @parameterized_resolver.union_defined = !union.nil?
      tags = {} of String => Lexer::Token::Tag?
      parameterized_rules.each { |rule| tags[rule.name] = rule.tag if rule.parameters.empty? }
      terms.each do |symbol|
        tags[symbol.name] = symbol.tag
        if name = symbol.alias_name
          tags[name] = symbol.tag
        end
      end
      types.each { |type| tags[type.id.name] = type.tag }
      @parameterized_resolver.declared_tags = tags
      validate_inline_rules!
      @parameterized_resolver.logical_locations = @locations || inline_locations?

      while @rule_builders.any?(&.has_inline_rules?)
        @rule_builders = @rule_builders.flat_map do |builder|
          if builder.has_inline_rules?
            Inline::Resolver.new(builder).resolve
          else
            [builder]
          end
        end
      end
    end

    private def uses_locations?(action : Node::RuleRhs::Action?)
      action.try(&.code.references.any? { |ref| ref.type == :at }) || false
    end

    private def inline_locations? : Bool
      return true if @rule_builders.any? { |builder| uses_locations?(builder.action) || builder.rhs.any? { |node| node.is_a?(Node::RuleRhs::Action) && uses_locations?(node) } }
      return false unless parameterized_rules.any? { |rule| rule.rhs.any? { |rhs| uses_locations?(rhs.action) } }
      pending = @rule_builders.flat_map(&.rhs)
      visited = Set(Tuple(Parameterized::Rule, String)).new
      while node = pending.pop?
        next unless node.is_a?(Node::RuleRhs::ValueNode)
        rule = @parameterized_resolver.find_inline(node)
        rule ||= @parameterized_resolver.find_rule(node) if node.is_a?(Node::RuleRhs::InstantiateRule)
        next unless rule && visited.add?({rule, location_instance_key(node)})
        args = node.is_a?(Node::RuleRhs::InstantiateRule) ? node.args : [] of Node::RuleRhs::Value
        bindings = @parameterized_resolver.bind(rule, args)
        rule.rhs.each do |rhs|
          return true if uses_locations?(rhs.action)
          rhs.symbols.each { |symbol| pending << bindings.resolve_symbol(symbol) }
        end
      end
      false
    end

    private def location_instance_key(node : Node::RuleRhs::ValueNode) : String
      if location_instance_size(node) > Parameterized::Resolver::MAX_INSTANCE_SIZE
        raise node.location.generate_error_message("Expansion of parameterized rule `#{node.name}` exceeds #{Parameterized::Resolver::MAX_INSTANCE_SIZE} symbols")
      end
      location_expression(node)
    end

    private def location_instance_size(node : Node::RuleRhs::ValueNode) : Int32
      return 1 unless node.is_a?(Node::RuleRhs::InstantiateRule)
      size = 1
      node.args.each do |arg|
        size += location_instance_size(arg)
        return size if size > Parameterized::Resolver::MAX_INSTANCE_SIZE
      end
      size
    end

    private def location_expression(node : Node::RuleRhs::ValueNode) : String
      if node.is_a?(Node::RuleRhs::InstantiateRule)
        "#{node.name}(#{node.args.map { |arg| location_expression(arg) }.join(",")})"
      else
        node.name
      end
    end

    private def validate_inline_rules!
      visiting = {} of Parameterized::Rule => Bool
      visited = {} of Parameterized::Rule => Bool
      parameterized_rules.select(&.inline?).each do |rule|
        validate_inline_rule!(rule, visiting, visited)
      end
    end

    private def validate_inline_rule!(rule : Parameterized::Rule, visiting : Hash(Parameterized::Rule, Bool), visited : Hash(Parameterized::Rule, Bool))
      return if visited[rule]?
      raise "Recursive inline rule: #{rule.name}" if visiting[rule]?

      visiting[rule] = true
      rule.rhs.each do |rhs|
        rhs.symbols.each do |symbol|
          next if rule.parameters.any? { |parameter| parameter.s_value == symbol.name }
          if inline_rule = @parameterized_resolver.find_inline(symbol)
            validate_inline_rule!(inline_rule, visiting, visited)
          end
        end
      end
      visiting.delete(rule)
      visited[rule] = true
    end

    def normalize_rules
      add_accept_rule
      @parameterized_resolver.reserved_names.concat(terms.map(&.name))
      @parameterized_resolver.reserved_names.concat(@rule_builders.compact_map(&.lhs.try(&.name)))
      setup_rules
      seen = Set(Int32).new
      @rule_builders.each do |builder|
        builder.rules.each do |rule|
          next unless seen.add?(rule.id || raise "Missing normalized rule ID")
          lhs_id = rule._lhs
          add_nterm(lhs_id, nil, rule.lhs_tag, location: rule._lhs_location) if lhs_id
          @rules << rule
        end
      end
      @rules.sort_by! { |rule| rule.id || 0 }
    end

    def setup_rules
      @rule_builders.each(&.setup_rules)
    end

    def add_accept_rule
      raise "no rules in the input grammar" if @rule_builders.empty?
      accept = @accept_symbol || raise "Accept symbol not initialized"
      eof = @eof_symbol || raise "EOF symbol not initialized"
      if start = @start_nterm
        start_id = Grammar::Symbol::Id.from_token(start)
        start_location = start.location
        lineno = start.line
      else
        builder = @rule_builders.first
        start_id = builder.lhs || raise "Rule LHS not initialized"
        start_location = builder.lhs_location
        lineno = builder.line
      end
      @rules << Rule.new(
        id: @rule_counter.increment_rule_id,
        _lhs: accept.id,
        _rhs: [start_id, eof.id],
        _rhs_locations: [start_location, nil] of Lexer::Location?,
        lineno: lineno
      )
    end

    def collect_symbols
      @rules.flat_map(&._rhs!).each do |id|
        add_term(id) if id.char?
      end
    end

    def set_lhs_and_rhs
      @rules.each do |rule|
        if lhs_id = rule._lhs
          rule.lhs = find_symbol_by_id!(lhs_id, location: rule._lhs_location)
        end
        rule.rhs = rule._rhs!.map_with_index do |id, index|
          location = rule._rhs_locations.try { |locations| locations[index]? }
          find_symbol_by_id!(id, location: location)
        end
      end
    end

    def fill_default_precedence
      @rules.each do |rule|
        next if rule.precedence_sym
        precedence_sym = nil
        rule.rhs!.each do |sym|
          precedence_sym = sym if sym.term?
        end
        rule.precedence_sym = precedence_sym
      end
    end

    def fill_symbols
      fill_symbol_number
      retained_types = @types.reject do |type|
        parameterized_resolver.find_inline_by_name(type.id.name, 0) && nterms.none? { |symbol| symbol.id == type.id }
      end
      symbols_resolver.fill_nterm_type(retained_types)
      symbols_resolver.fill_printer(@printers)
      symbols_resolver.fill_destructor(@destructors)
      symbols_resolver.fill_error_token(@error_tokens)
      sort_symbols_by_number!
    end

    def prepend_parameterized_rules(rules : Array(Parameterized::Rule)) : Array(Parameterized::Rule)
      @parameterized_resolver.rules = rules + @parameterized_resolver.rules
    end

    def prepare
      resolve_inline_rules
      normalize_rules
      collect_symbols
      set_lhs_and_rhs
      fill_default_precedence
      fill_symbols
      fill_sym_to_rules
      sort_precedence
      compute_nullable
      compute_first_set
      set_locations
    end

    def validate!
      symbols_resolver.validate!
      keep_unreachable_state?
      validate_no_precedence_for_nterm!
      validate_rule_lhs_is_nterm!
      validate_duplicated_precedence!
    end

    def find_rules_by_symbol!(sym : Grammar::Symbol)
      find_rules_by_symbol(sym) || raise "Rules for #{sym} not found"
    end

    def find_rules_by_symbol(sym : Grammar::Symbol)
      number = sym.number
      return unless number
      @sym_to_rules[number]?
    end

    def select_rules_by_s_value(value : String)
      @rules.select { |rule| rule.lhs.try(&.name) == value }
    end

    def unique_rule_s_values
      values = @rules.compact_map { |rule| rule.lhs.try(&.name) }
      values.uniq!
      values
    end

    def ielr_defined?
      @define.has_key?("lr.type") && @define["lr.type"] == "ielr"
    end

    def keep_unreachable_state?
      define_boolean?("lr.keep-unreachable-state")
    end

    def eliminate_unit_rules?
      define_boolean?("lr.eliminate-unit-rules")
    end

    private def define_boolean?(name : String)
      return false unless @define.has_key?(name)
      case @define[name]
      when nil, "", "true" then true
      when "false"         then false
      else
        raise "invalid value for %define Boolean variable '#{name}'"
      end
    end

    def fill_sym_to_rules
      @rules.each do |rule|
        lhs = rule.lhs
        next unless lhs
        number = lhs.number
        next unless number
        @sym_to_rules[number] ||= [] of Rule
        @sym_to_rules[number] << rule
      end
      @rules
    end

    def validate_no_precedence_for_nterm!
      errors = [] of String
      nterms.each do |nterm|
        precedence = nterm.precedence
        next unless precedence
        errors << "[BUG] Precedence #{nterm.name} (line: #{precedence.lineno}) is defined for nonterminal symbol (line: #{symbols_resolver.nterm_location(nterm).try(&.first_line)}). Precedence can be defined for only terminal symbol."
      end
      raise errors.join("\n") unless errors.empty?
    end

    def validate_rule_lhs_is_nterm!
      errors = [] of String
      rules.each do |rule|
        lhs = rule.lhs
        next unless lhs
        next if lhs.nterm?
        errors << "[BUG] LHS of #{rule.display_name} (line: #{rule.lineno}) is terminal symbol. It should be nonterminal symbol."
      end
      raise errors.join("\n") unless errors.empty?
    end

    def validate_duplicated_precedence!
      errors = [] of String
      seen = {} of Grammar::Symbol? => Precedence
      precedences.each do |prec|
        symbol = prec.symbol
        if first = seen[symbol]?
          errors << "%#{prec.type} redeclaration for #{(symbol || raise "Precedence symbol not initialized").name} (line: #{prec.lineno}) previous declaration was %#{first.type} (line: #{first.lineno})"
        else
          seen[symbol] = prec
        end
      end
      raise errors.join("\n") unless errors.empty?
    end

    def set_locations
      @locations = @locations || @rules.any?(&.contains_at_reference?)
    end

    private def sort_precedence
      # Compute every key before sorting; failed comparisons leave the canonical
      # array untouched, and equal (including nil) keys retain declaration order.
      sorted = @precedences.map do |prec|
        symbol = prec.symbol || raise "Precedence symbol not initialized"
        {prec, symbol.number}
      end
      sorted.sort! do |left, right|
        first = left[1]
        second = right[1]
        if first && second
          first <=> second
        elsif first.nil? && second.nil?
          0
        else
          raise ArgumentError.new("Precedence symbol numbers are not comparable")
        end
      end
      sorted.each_with_index { |entry, index| @precedences[index] = entry[0] }
      @precedences
    end

    private def compute_nullable
      @rules.each do |rule|
        if rule.empty_rule?
          rule.nullable = true
        elsif rule.rhs!.any?(&.term?)
          rule.nullable = false
        end
      end

      loop do
        rules_without_nullable = @rules.select { |rule| rule.nullable.nil? }
        nterms_without_nullable = nterms.select { |nterm| nterm.nullable.nil? }
        rule_count_1 = rules_without_nullable.size
        nterm_count_1 = nterms_without_nullable.size

        rules_without_nullable.each do |rule|
          rule.nullable = true if rule.rhs!.all? { |sym| sym.nullable == true }
        end

        nterms_without_nullable.each do |nterm|
          find_rules_by_symbol!(nterm).each do |rule|
            nterm.nullable = true if rule.nullable == true
          end
        end

        rule_count_2 = @rules.count { |rule| rule.nullable.nil? }
        nterm_count_2 = nterms.count { |nterm| nterm.nullable.nil? }
        break if rule_count_1 == rule_count_2 && nterm_count_1 == nterm_count_2
      end

      rules.select { |rule| rule.nullable.nil? }.each(&.nullable=(false))
      nterms.select { |nterm| nterm.nullable.nil? }.each(&.nullable=(false))
    end

    private def compute_first_set
      terms.each do |term|
        term.first_set = Set{term}
        if number = term.number
          term.first_set_bitmap = Bitmap.from_array([number])
        else
          term.first_set_bitmap = Bitmap.from_array([] of Int32)
        end
      end

      nterms.each do |nterm|
        nterm.first_set = Set(Grammar::Symbol).new
        nterm.first_set_bitmap = Bitmap.from_array([] of Int32)
      end

      loop do
        changed = false
        @rules.each do |rule|
          lhs = rule.lhs
          next unless lhs
          rule.rhs!.each do |sym|
            lhs_bitmap = lhs.first_set_bitmap || Bitmap.from_array([] of Int32)
            sym_bitmap = sym.first_set_bitmap || Bitmap.from_array([] of Int32)
            merged = lhs_bitmap | sym_bitmap
            if merged != lhs_bitmap
              changed = true
              lhs.first_set_bitmap = merged
            end
            break unless sym.nullable == true
          end
        end
        break unless changed
      end

      nterms.each do |nterm|
        nterm.first_set = Bitmap.to_array(nterm.first_set_bitmap || Bitmap.from_array([] of Int32)).map do |number|
          find_symbol_by_number!(number)
        end.to_set
      end
    end

    struct PercentCode
      getter name : String
      getter code : String

      def initialize(@name : String, @code : String)
      end

      # Retain native construction and name access while exposing source strings.
      def initialize(name : String, code : Lexer::Token::UserCode)
        initialize(name, code.s_value)
      end

      def id : String
        name
      end
    end

    struct CodeDeclaration
      getter targets : Array(Lexer::Token::Base)
      getter code : Lexer::Token::UserCode
      getter lineno : Int32

      def initialize(@targets : Array(Lexer::Token::Base), @code : Lexer::Token::UserCode, lineno : Int32? = nil)
        @lineno = lineno || code.line
      end
    end
  end
end
