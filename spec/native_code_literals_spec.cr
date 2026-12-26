require "./deferred/generator_correctness/support"

private def regex_action(locations : Bool, pattern : String = "@x") : String
  source = <<-CRG
    grammar RegexLiteralContract
      #{locations ? "locations" : ""}
      tokens do
        token A : String = "@x"
      end
      rule start : Bool
        | x: A => /#{pattern}/.matches?(x)
      end
    end
    CRG
  grammar = DeferredGeneratorCorrectness.lower_crg(source)
  states = Lrama::States.new(grammar)
  states.compute
  tables = Lrama::TableBuilder.new(states, grammar).to_tables
  generated = String.build { |io| Lrama::Generator::Crystal.new(grammar, tables, "RegexContract").render(io) }
  generated.each_line.find(&.includes?(".matches?(")) || raise "Missing generated regex action"
end

describe "C4: regex literals are opaque to location rewriting" do
  it "preserves an ordinary regex (helper control)" do
    regex_action(false, "x").should contain("/x/")
  end

  it "does not require locations for @x inside a regex" do
    regex_action(false).should contain("/@x/")
  end

  it "preserves literal content when locations are enabled" do
    regex_action(true).should contain("/@x/")
  end
end

private def c4_generate(expression : String, locations : Bool = true) : String
  source = <<-CRG
    grammar NativeLiteralContract
      #{locations ? "locations" : ""}
      tokens do
        token A : String = "@x"
      end
      rule start : String
        | x: A => <<<
    #{expression.lines.map { |line| "      #{line}" }.join("\n")}
        >>>
      end
    end
    CRG
  grammar = DeferredGeneratorCorrectness.lower_crg(source)
  states = Lrama::States.new(grammar)
  states.compute
  tables = Lrama::TableBuilder.new(states, grammar).to_tables
  String.build { |io| Lrama::Generator::Crystal.new(grammar, tables, "NativeContract").render(io) }
end

describe "C4 shared action and converter lexical contract" do
  it "protects value-reference text in regexes in the later reference pass" do
    c4_generate(%q(/$1/.source)).should contain(%q(/$1/.source))
  end

  it "protects percent strings from both rewriting passes" do
    c4_generate(%q(%q(@x $1)), false).should contain(%q(%q(@x $1)))
  end

  it "rewrites real code in regex interpolation and preserves the surrounding literal" do
    generated = c4_generate(%q(/#{@x.try(&.first_line)}@x$1/.source))
    generated.should contain(%q(/#{location_stack[stack_base + 0].try(&.first_line)}@x$1/.source))
  end

  it "rewrites real positional references and division outside literals" do
    generated = c4_generate(%q({$1, @1, 12 / 3, 12 // 5}.to_s))
    generated.should contain("value_stack[stack_base + 0]")
    generated.should contain("location_stack[stack_base + 0]")
    generated.should contain("12 / 3, 12 // 5")
  end

  it "does not let a regex end a converter block" do
    source = <<-CRG
      grammar ConverterLiteralContract
        tokens do
          token A : String = /.+/ do |text|
            /end @x $1/.source + text
          end
        end
        rule start : String
          | A => A
        end
      end
      CRG
    grammar = DeferredGeneratorCorrectness.lower_crg(source)
    grammar.lexer_spec.should_not be_nil
  end

  it "rewrites real heredoc interpolation without touching literal reference text" do
    generated = c4_generate(<<-'CR')
      text = <<-TEXT
      @x $1 #{@x.try(&.first_line)}
      TEXT
      text
      CR
    generated.should contain(%q(@x $1 #{location_stack[stack_base + 0].try(&.first_line)}))
  end
end

describe "C4 literal, interpolation and boundary qualification" do
  {
    %q(/[@$1x]+/i.source),
    %q(/\/@x\//.source),
    %q(%r(@x $1).source),
    %q(%r[@x $1].source),
    %q(%r{@x $1}.source),
    %q(%r<@x $1>.source),
    %q(%r|@x $1|.source),
    %q(%q(@x ($1))),
    %q(%Q(@x $1 #{x})),
    %q(%w(@x $1).join),
    %q(%W(@x $1 #{x}).join),
    %q(%i(@x).join),
    %q(%(@x $1)),
    %q(%[@x $1]),
    %q(%{@x $1}),
    %q(%<@x $1>),
    %q(%|@x $1|),
    %q("@x $1 \"@x\""),
  }.each do |expression|
    it "preserves #{expression} without requiring locations" do
      c4_generate(expression, false).should contain(expression)
    end
  end

  it "ignores references and delimiters in comments and chars" do
    generated = c4_generate(<<-CR, false)
      # @x $1 /end/ >>>
      {'@', '$', '{', '}'}.join
      CR
    generated.should contain("# @x $1 /end/ >>>")
    generated.should contain("{'@', '$', '{', '}'}.join")
  end

  it "rewrites interpolation in percent strings and percent regexes" do
    generated = c4_generate(%q({ %Q(@x $1 #{@span.try(&.first_line)}), %r{@x#{@x.try(&.first_line)}$1}.source}.to_s))
    generated.should contain(%q(%Q(@x $1 #{location.try(&.first_line)})))
    generated.should contain(%q(%r{@x#{location_stack[stack_base + 0].try(&.first_line)}$1}.source))
  end

  it "handles nested interpolation with code braces, nested literals and comments" do
    generated = c4_generate(<<-'CR')
      "#{ {"key" => "#{@x.try(&.first_line)} @x $1"}["key"] }"
      CR
    generated.should contain(%q("#{location_stack[stack_base + 0].try(&.first_line)} @x $1"))
  end

  it "keeps single-quoted heredocs opaque even at interpolation markers" do
    generated = c4_generate(<<-'CR', false)
      text = <<-'TEXT'
      @x $1 #{@x}
      TEXT
      text
      CR
    generated.should contain(%q(@x $1 #{@x}))
  end

  it "keeps operator-method arguments executable" do
    generated = c4_generate(%q({12./($1.size), 12.%(@x.try(&.first_line) || 1)}.to_s))
    generated.should contain("12./(value_stack[stack_base + 0]")
    generated.should contain("12.%(location_stack[stack_base + 0]")
  end

  it "keeps UTF-8 literal bytes and original character offsets" do
    text = %q("λ @x $1"; /@x$1/; $1; @1)
    code = Lrama::Lexer::Token::UserCode.new(text, native: true)
    refs = code.references
    refs.map(&.type).should eq([:dollar, :at])
    refs.map { |ref| text[ref.first_column...ref.last_column] }.should eq(["$1", "@1"])
    refs.first.first_column.should eq(text.rindex("$1"))
  end

  it "still validates real location references outside literals and inside interpolation" do
    expect_raises(ParseError, "@x requires `locations`") { c4_generate(%q(@x.to_s), false) }
    expect_raises(ParseError, "@span requires `locations`") { c4_generate(%q(/#{@span}/.source), false) }
  end

  {
    { %q(%R{@x}), "unsupported native percent literal %R" },
    { %q(%r!@x!), "native percent literals require" },
    { %q(consume /@x/), "ambiguous command-argument slash" },
    { %q({{ @x }}), "Crystal macro islands are not supported" },
    { %q(<<~TEXT), "unsupported native heredoc" },
    { %q(/unterminated @x), "unterminated native literal" },
  }.each do |expression, message|
    it "diagnoses #{expression} instead of silently rewriting it" do
      expect_raises(ParseError, message) { c4_generate(expression, false) }
    end
  end

  it "reports unsupported syntax at its original UTF-8 source line and column" do
    source = "grammar Broken\n  tokens do\n    token A : String = \"a\"\n  end\n  rule start : String\n    | A => \"λ\"; %R{@x}\n  end\nend\n"
    error = expect_raises(ParseError) { DeferredGeneratorCorrectness.lower_crg(source) }
    error.message.to_s.should contain("deferred.crg:6:16:")
    error.message.to_s.should contain("%R{@x}")
  end
end

describe "C4 emission and scope boundaries" do
  {"%x(@x $1)", "`@x $1`"}.each do |literal|
    it "protects command literal #{literal} without executing it" do
      c4_generate("typeof(" + literal + ").to_s", false).should contain(literal)
    end
  end

  it "preserves multiline payload and fence text through every emission layer" do
    expression = "%q(\npayload @x $1\n>>>\n)"
    generated = c4_generate(expression, false)
    generated.should contain("payload @x $1")
    generated.should contain(">>>")
    generated.should_not contain("payload location_stack")
  end

  it "preserves CRLF and trailing literal spaces while changing code indentation" do
    code = "value = %q(\r\nλ @x $1  \r\n)\r\nvalue"
    indented = Lrama::NativeCode.indent(code, "    ")
    indented.should contain("%q(\r\nλ @x $1  \r\n)")
    Lrama::NativeCode.dedent(indented).should contain("%q(\r\nλ @x $1  \r\n)")
  end

  it "recognizes compact division for bound locals and explicit positional values" do
    generated = c4_generate(%q({12 /2/3, x /2/3, $1 /2/3}.to_s))
    generated.should contain("12 /2/3, x /2/3, value_stack[stack_base + 0]")
  end
end

describe "C4 converter keyword roles" do
  {":end", "{end: text}", "(1..2).\nend"}.each do |expression|
    it "does not end a converter at #{expression}" do
      source = <<-CRG
        grammar ConverterRoles
          tokens do
            token A : String = /.+/ do |text|
              value = #{expression}
              text
            end
          end
          rule start : String
            | x: A => x
          end
        end
        CRG
      DeferredGeneratorCorrectness.lower_crg(source).lexer_spec.should_not be_nil
    end
  end
end
