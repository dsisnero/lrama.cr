# ameba:disable Lint/SpecFilename
# Intentionally opt-in; promote repaired contracts to *_spec.cr before phase closure.
require "./support"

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

describe "C4 deferred: regex literals are opaque to location rewriting" do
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
