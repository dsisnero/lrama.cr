require "codespan"

module Lrama
  module Runtime
    module Diagnostics
      DEFAULT_FILE_NAME = "<input>"
      FILE_ID           = 0

      def self.render(
        diagnostics : Array(Codespan::Reporting::Diagnostic),
        source : String?,
        file_name : String = DEFAULT_FILE_NAME,
        config : Codespan::Reporting::Term::Config = Codespan::Reporting::Term::Config.default,
      ) : String
        String.build do |io|
          emit(io, diagnostics, source, file_name, config)
        end
      end

      def self.emit(
        io : IO,
        diagnostics : Array(Codespan::Reporting::Diagnostic),
        source : String?,
        file_name : String = DEFAULT_FILE_NAME,
        config : Codespan::Reporting::Term::Config = Codespan::Reporting::Term::Config.default,
      ) : Nil
        files = Codespan::Reporting::Files::SimpleFiles.new
        files.add(file_name, source) if source
        diagnostics.each do |diagnostic|
          Codespan::Reporting::Term.emit_to_string(io, config, files, diagnostic)
        end
      end
    end
  end
end
