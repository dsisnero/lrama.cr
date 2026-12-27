require "./spec_helper"

private def product_configuration(lr_type : String, lac : String?, crg : Bool)
  defines = {} of String? => String?
  defines["parse.lac"] = lac if lac
  grammar = if crg
              file = Lrama::Lexer::GrammarFile.new("configuration.crg", <<-CRG)
                grammar Configuration
                  lr :#{lr_type}
                  tokens do
                    token A : String = "a"
                  end
                  rule start : String
                    | a: A => a
                  end
                end
                CRG
              Lrama::Crg::Lowerer.new(Lrama::Crg::Parser.new(file).parse, file, defines, false).lower
            else
              file = Lrama::Lexer::GrammarFile.new("configuration.y", <<-Y)
                %define lr.type #{lr_type}
                %token A
                %lexer {
                  token A "a" string
                }
                %%
                start: A;
                Y
              Lrama::GrammarParser.new(Lrama::Lexer.new(file), define: defines).parse
            end
  grammar.prepare
  grammar.validate!
end

describe "Supported generated parser configurations" do
  [false, true].each do |crg|
    language = crg ? "crg" : "y"
    ["none", "false", "0", "off", "no", "typo"].each do |lac|
      it "rejects explicit PSLR parse.lac=#{lac} in #{language}" do
        expect_raises(ParseError, /PSLR requires full LAC/) do
          product_configuration("pslr", lac, crg)
        end
      end
    end
    ["full", "true", "1", "yes", "on", " FULL "].each do |lac|
      it "accepts explicit PSLR full-LAC alias #{lac.inspect} in #{language}" do
        product_configuration("pslr", lac, crg)
      end
    end
    it "keeps PSLR full LAC as the default in #{language}" do
      product_configuration("pslr", nil, crg)
    end
    ["lalr", "ielr"].each do |lr_type|
      ["none", "full"].each do |lac|
        it "keeps #{lr_type} with parse.lac=#{lac} in #{language}" do
          product_configuration(lr_type, lac, crg)
        end
      end
    end
  end
end
