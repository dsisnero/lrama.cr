# ameba:disable Lint/SpecFilename
require "./support"

private class C5ReadingStates < DeferredGeneratorCorrectness::ReplayParser
  getter reading_states = [] of Int32

  protected def state_profile_for(state : Int32) : Lrama::Runtime::TokenProfile?
    @reading_states << state
    nil
  end
end

describe "PSLR successor paths to the same origin" do
  it "keeps the scanner context after four synthetic D tokens separate" do
    grammar = DeferredGeneratorCorrectness.lower_crg(<<-CRG)
      grammar SameOriginPaths
        lr :pslr
        tokens do
          token A : String = /ba/
          token D : String = /[a-c]+/
          lex_prec D <~ A
        end
        rule start : String
          | n0, A => "s"
        end
        rule n0 : String
          | D => "d"
          | n0, n0, n0 => "n"
        end
      end
      CRG
    states = Lrama::States.new(grammar)
    states.compute
    states.compute_pslr
    table = Lrama::TableBuilder.new(states, grammar)
    parser = C5ReadingStates.new(table)
    d = grammar.find_symbol_by_s_value!("D").number || raise "Missing D"
    parser.execute([d, d, d, d])
    state_id = parser.reading_states.last
    accepts = states.scanner_accepts || raise "Missing scanner accepts"
    scanner_state = accepts.dfa_state_for("INITIAL", "ba") || raise "Missing scanner path"
    accepts.token(state_id, "INITIAL", scanner_state).should eq("D")
  end
end
