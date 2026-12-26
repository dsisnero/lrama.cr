# ameba:disable Lint/SpecFilename
# Intentionally opt-in; promote repaired contracts to *_spec.cr before phase closure.
require "./support"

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

describe "C5 deferred: PSLR patterns must be nonempty (LEX-02 seed)" do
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
