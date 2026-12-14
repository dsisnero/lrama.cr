require "./spec_helper"

private def params_render(text : String)
  grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("params.y", text))).parse
  grammar.prepare
  states = Lrama::States.new(grammar, Lrama::Tracer.new(IO::Memory.new))
  states.compute
  generator = Lrama::Generator::Crystal.new(grammar, Lrama::TableBuilder.new(states, grammar).to_tables)
  output = IO::Memory.new
  generator.render(output)
  output.to_s
end

private def params_text(declarations : String)
  declarations + "\n%token NUM\n%lexer {\n token NUM /[0-9]+/ int\n}\n%%\nstart: NUM;\n"
end

describe "Generated plural parameters" do
  it "renders every parser and lexer field and constructor argument in declaration order" do
    output = params_render(File.read("spec/fixtures/generator_params/common.y"))
    output.should contain("getter base : Int32")
    output.should contain("getter shared : Array(Int32)")
    output.should contain("getter delta : Int32")
    output.should contain("def initialize(@base : Int32, @shared : Array(Int32), @delta : Int32, @debug : Bool = false)")
    output.should contain("def initialize(@input : String, @shared : Array(Int32), @prefix : String, @suffix : String)")
  end

  it "ignores empty native parameter blocks without discarding earlier parameters" do
    output = params_render(File.read("spec/fixtures/generator_params/empty.y"))
    output.should contain("def initialize(@factor : Int32, @debug : Bool = false)")
    output.should contain("def initialize(@input : String, @factor : Int32)")
  end

  ["parse", "lex"].each do |kind|
    it "rejects a malformed early %#{kind}-param instead of hiding it behind a later block" do
      expect_raises(ArgumentError, "Invalid %#{kind}-param format") do
        params_render(params_text("%#{kind}-param {invalid} {valid : Int32}"))
      end
    end

    it "rejects duplicate %#{kind}-param names, including common params" do
      expect_raises(ArgumentError, "Duplicate %#{kind}-param name: shared") do
        params_render(params_text("%param {shared : Int32}\n%#{kind}-param {shared : Int32}"))
      end
    end
  end

  {"parse" => "debug", "lex" => "input"}.each do |kind, name|
    it "rejects reserved %#{kind}-param name #{name}" do
      expect_raises(ArgumentError, "Reserved %#{kind}-param name: #{name}") do
        params_render(params_text("%#{kind}-param {#{name} : Int32}"))
      end
    end
  end

  [{"parse", "initial_location"}, {"parse", "reduction_location"}, {"parse", "runtime_before_reduce"}, {"lex", "location_index"}, {"lex", "line"}, {"lex", "column"}, {"parse", "state_stack"}, {"parse", "cst_data"}, {"lex", "logos_lexer"}, {"lex", "index"}, {"parse", "class"}, {"lex", "_"}].each do |kind, name|
    it "rejects a generated field or keyword collision: #{kind}/#{name}" do
      expect_raises(ArgumentError, "Reserved %#{kind}-param name: #{name}") do
        params_render(params_text("%#{kind}-param {#{name} : Int32}"))
      end
    end
  end

  ["Upper : Int32", "1value : Int32", "@value : Int32", "value :"].each do |declaration|
    it "reports invalid native parameter syntax: #{declaration}" do
      expect_raises(ArgumentError, "Invalid %parse-param format") do
        params_render(params_text("%parse-param {#{declaration}} {valid : Int32}"))
      end
    end
  end
end
