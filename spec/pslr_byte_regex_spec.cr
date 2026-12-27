require "./deferred/generator_correctness/support"

private def c5_pattern_accepts(pattern : String, input : Bytes) : Bool
  ast = Lrama::LexerSpec::RegexParser.new(pattern, 1).parse
  dfa = Lrama::LexerBuilder.pattern_dfa(ast)
  state = 0
  input.each do |byte|
    state = dfa.transitions[state][byte]
    return false if state < 0
  end
  dfa.accept[state] >= 0
end

describe "C5 minimized byte-regex contracts" do
  it "keeps newline outside dot, while retaining NUL and high bytes" do
    c5_pattern_accepts(".", Bytes[10]).should be_false
    c5_pattern_accepts(".", Bytes[0]).should be_true
    c5_pattern_accepts(".", Bytes[255]).should be_true
  end

  {"\\w" => Bytes[97], "\\d" => Bytes[48], "\\s" => Bytes[10], "\\x00" => Bytes[0], "[\\x80-\\xff]" => Bytes[255]}.each do |pattern, bytes|
    it "recognizes #{pattern.inspect} as bytes" do
      c5_pattern_accepts(pattern, bytes).should be_true
    end
  end

  it "rejects a PSLR rule token with no scanner pattern" do
    expect_raises(ParseError, /pattern/i) do
      DeferredGeneratorCorrectness.lower_y("%define lr.type pslr\n%token A\n%%\ns: A;\n")
    end
  end
end
