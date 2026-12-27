require "./deferred/generator_correctness/support"

private def validate_pslr_pattern(pattern : String, crg : Bool)
  grammar = if crg
              DeferredGeneratorCorrectness.lower_crg(<<-CRG)
                grammar NullableContract
                  lr :pslr
                  tokens do
                    token A : String = /#{pattern}/
                  end
                  rule start : String
                    | A => "a"
                  end
                end
                CRG
            else
              DeferredGeneratorCorrectness.lower_y(<<-Y)
                %define lr.type pslr
                %token A
                %lexer {
                  token A /#{pattern}/ string
                }
                %%
                start: A;
                Y
            end
  states = Lrama::States.new(grammar)
  states.compute
  states.compute_pslr
  states.validate!(Lrama::Logger.new(IO::Memory.new))
end

describe "C5: PSLR patterns must be nonempty (LEX-02 seed)" do
  [false, true].each do |crg|
    it "accepts nonnullable patterns in #{crg ? ".crg" : ".y"} (helper control)" do
      validate_pslr_pattern("a+", crg)
    end

    ["a*", "a?"].each do |pattern|
      it "rejects /#{pattern}/ in #{crg ? ".crg" : ".y"} with a grammar diagnostic" do
        error = expect_raises(ParseError, /nullable|empty/i) do
          validate_pslr_pattern(pattern, crg)
        end
        error.message.to_s.should contain("deferred.")
      end
    end
  end
end

describe "PSLR shared regex AST nullability" do
  {false, true}.each do |crg|
    {"", "(a|)", "(a?)(b*)", "a{0}", "a{0,2}", "(a*)+"}.each do |pattern|
      it "rejects /#{pattern}/ by AST semantics in #{crg ? ".crg" : ".y"}" do
        error = expect_raises(ParseError, /nullable|empty/i) { validate_pslr_pattern(pattern, crg) }
        error.message.to_s.should contain("deferred.")
      end
    end
    {"a*b", "(a|b)+", "a{1,2}", "\\x00+", "[\\x80-\\xff]+"}.each do |pattern|
      it "keeps nonnullable /#{pattern}/ valid in #{crg ? ".crg" : ".y"}" do
        validate_pslr_pattern(pattern, crg)
      end
    end
  end

  {"skip", "layout"}.each do |kind|
    it "rejects nullable #{kind} rules with the original source line" do
      source = "grammar NullableLayout\n  lr :pslr\n  tokens do\n    #{kind} /a*/\n    token B : String = /b/\n  end\n  rule start : String\n    | B => \"b\"\n  end\nend\n"
      error = expect_raises(ParseError, /nullable|empty/i) { DeferredGeneratorCorrectness.lower_crg(source) }
      error.message.to_s.should contain("deferred.crg:4:")
      error.message.to_s.should contain("#{kind} /a*/")
    end
  end

  {"lalr", "ielr"}.each do |mode|
    it "preserves the existing nullable scanner boundary in #{mode}" do
      source = "%define lr.type #{mode}\n%token A\n%lexer {\n token A /a*/ string\n}\n%%\nstart: A;\n"
      DeferredGeneratorCorrectness.lower_y(source).lexer_spec.should_not be_nil
    end
  end
end
