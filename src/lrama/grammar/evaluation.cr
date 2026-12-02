module Lrama
  class Grammar
    def evaluate_nodes
      nodes.each do |node|
        validate_node_literals(node)
        evaluate_node(node)
      end
    end

    private def evaluate_node(node : Node::Base)
      return if evaluate_option_node(node) || evaluate_hook_node(node) || evaluate_code_node(node) || evaluate_param_node(node) || evaluate_symbol_node(node)
      case node
      when Node::Rule
        evaluate_rule_node(node)
      when Node::ParameterizedRule
        evaluate_parameterized_node(node)
      when Node::NativeLexerDecl
        self.lexer_spec = LexerSpec::Parser.new(node.code.s_value, node.code.line).parse
      when Node::NativeToken
        # Native lexical-history readers derive from these nodes.
      else
        raise "Unknown declaration node: #{node}"
      end
    end

    private def evaluate_parameterized_node(node : Node::ParameterizedRule)
      rhs_list = node.rhs_list.map do |nodes|
        rhs = Parameterized::Rhs.new
        nodes.each do |part|
          case part
          when Node::RuleRhs::Symbol, Node::RuleRhs::InstantiateRule then rhs.symbols << part
          when Node::RuleRhs::Action                                 then rhs.action = part
          when Node::RuleRhs::Prec                                   then rhs.precedence_sym = find_symbol_by_id!(Symbol::Id.from_token(part.token), location: part.location)
          when Node::RuleRhs::Empty
          else raise "Unknown RHS node: #{part}"
          end
        end
        rhs
      end
      add_parameterized_rule(Parameterized::Rule.new(node.name, node.parameters, rhs_list, tag: node.tag, inline: node.is_inline))
    end

    private def evaluate_rule_node(node : Node::Rule)
      builder = create_rule_builder(rule_counter, midrule_action_counter)
      builder.line = (node.rhs.first? || node).location.first_line
      builder.lhs = Symbol::Id.from_token(node.id)
      builder.lhs_location = node.id.location
      builder.lhs_alias_name = node.alias_name
      node.rhs.each do |part|
        case part
        when Node::RuleRhs::Empty, Node::RuleRhs::InstantiateRule
          builder.add_rhs(part)
          builder.line = part.location.first_line
        when Node::RuleRhs::Symbol, Node::RuleRhs::Action
          builder.add_rhs(part)
        when Node::RuleRhs::Prec
          builder.precedence_sym = find_symbol_by_id!(Symbol::Id.from_token(part.token), location: part.location)
        else
          raise "Unknown RHS node: #{part}"
        end
      end
      builder.complete_input
      add_rule_builder(builder)
    end

    private def evaluate_option_node(node : Node::Base) : Bool
      case node
      when Node::DefineDecl    then define[node.variable] = node.value
      when Node::ExpectDecl    then self.expect = node.number
      when Node::RequireDecl   then self.required = true
      when Node::NoStdlibDecl  then self.no_stdlib = true
      when Node::LocationsDecl then self.locations = true
      else                          return false
      end
      true
    end

    private def evaluate_hook_node(node : Node::Base) : Bool
      case node
      when Node::AfterShiftDecl           then self.after_shift = node.id.s_value
      when Node::BeforeReduceDecl         then self.before_reduce = node.id.s_value
      when Node::AfterReduceDecl          then self.after_reduce = node.id.s_value
      when Node::AfterShiftErrorTokenDecl then self.after_shift_error_token = node.id.s_value
      when Node::AfterPopStackDecl        then self.after_pop_stack = node.id.s_value
      else                                     return false
      end
      true
    end

    private def evaluate_code_node(node : Node::Base) : Bool
      case node
      when Node::PrologueDecl
        self.prologue = node.code.s_value
        self.prologue_first_lineno = node.location.first_line
        aux.prologue = prologue
        aux.prologue_first_lineno = prologue_first_lineno
      when Node::EpilogueDecl
        self.epilogue = node.code.s_value
        self.epilogue_first_lineno = node.location.first_line + 1
        aux.epilogue = epilogue
        aux.epilogue_first_lineno = epilogue_first_lineno
      when Node::UnionDecl
        self.union_code = node.code
        self.union = Union.new(node.code, node.location.first_line)
      when Node::CodeDecl          then percent_codes << PercentCode.new(node.id.s_value, node.code)
      when Node::InitialActionDecl then self.initial_action = node.code
      else                              return false
      end
      true
    end

    private def evaluate_param_node(node : Node::Base) : Bool
      case node
      when Node::ParamDecl
        lex_params.concat(node.params.map(&.s_value))
        parse_params.concat(node.params.map(&.s_value))
      when Node::LexParamDecl   then lex_params.concat(node.params.map(&.s_value))
      when Node::ParseParamDecl then parse_params.concat(node.params.map(&.s_value))
      when Node::PrinterDecl    then printers << CodeDeclaration.new(node.ident_or_tags, node.code, node.location.first_line)
      when Node::DestructorDecl then destructors << CodeDeclaration.new(node.ident_or_tags, node.code, node.location.first_line)
      when Node::ErrorTokenDecl then error_tokens << CodeDeclaration.new(node.ident_or_tags, node.code, node.location.first_line)
      else                           return false
      end
      true
    end

    private def evaluate_symbol_node(node : Node::Base) : Bool
      case node
      when Node::TokenDecl
        node.tokens.each { |token| add_term(Symbol::Id.from_token(token.id), token.alias_name, token.tag, token.token_id, true, location: token.id.location) }
      when Node::TypeDecl, Node::NtermDecl
        node.symbols.each do |symbol|
          if node.is_a?(Node::NtermDecl) && find_term_by_s_value(symbol.id.s_value)
            raise ParseError.new("#{symbol.id.location.generate_error_message("symbol #{symbol.id.s_value} redeclared as a nonterminal")}\n")
          end
          add_type(symbol.id, symbol.tag)
        end
      when Node::StartDecl then set_start_nterm(node.id)
      when Node::PrecedenceDecl
        evaluate_precedence_node(node)
      else return false
      end
      true
    end

    private def evaluate_precedence_node(node : Node::PrecedenceDecl)
      node.tokens.each do |token|
        symbol = add_term(Symbol::Id.from_token(token.id), nil, token.tag, location: token.id.location)
        case node.type
        when :left       then add_left(symbol, node.number, token.location.first_line)
        when :right      then add_right(symbol, node.number, token.location.first_line)
        when :precedence then add_precedence(symbol, node.number, token.location.first_line)
        when :nonassoc   then add_nonassoc(symbol, node.number, token.location.first_line)
        else                  raise "Unknown precedence type: #{node.type}"
        end
      end
    end

    private def validate_node_literals(node : Node::Base)
      case node
      when Node::TokenDecl, Node::PrecedenceDecl      then node.tokens.each { |token| validate_node_literals(token) }
      when Node::TypeDecl, Node::NtermDecl            then node.symbols.each { |symbol| validate_node_literals(symbol) }
      when Node::Rule                                 then node.rhs.each { |part| validate_node_literals(part) }
      when Node::ParameterizedRule                    then node.rhs_list.each { |rhs| rhs.each { |part| validate_node_literals(part) } }
      when Node::RuleRhs::InstantiateRule             then node.args.each { |arg| validate_node_literals(arg) }
      when Node::Token, Node::Symbol                  then validate_literal_token(node.id)
      when Node::RuleRhs::Symbol, Node::RuleRhs::Prec then validate_literal_token(node.token)
      end
    end

    private def validate_literal_token(token : Lexer::Token::Base)
      return unless token.is_a?(Lexer::Token::Char)
      token.validate
      return if token.errors.empty?
      raise ParseError.new("#{token.location.generate_error_message(token.errors.join("\n"))}\n")
    end
  end
end
