module Lrama
  module Runtime
    # One completed parse, with diagnostics independent of subsequent parser reuse.
    # Semantic values and source strings retain their original identity.
    struct ParseResult(V)
      getter status : Int32
      getter value : V
      getter diagnostics : Array(Codespan::Reporting::Diagnostic)
      getter diagnostic_source : String?

      def initialize(
        @status : Int32,
        @value : V,
        diagnostics : Array(Codespan::Reporting::Diagnostic),
        @diagnostic_source : String? = nil,
      )
        @diagnostics = diagnostics.map do |diagnostic|
          Codespan::Reporting::Diagnostic.new(
            diagnostic.severity, diagnostic.code, diagnostic.message,
            diagnostic.labels.dup, diagnostic.notes.dup
          )
        end
      end

      # Recovery can accept an input while reporting errors.
      def accepted? : Bool
        @status == 0
      end

      # Warnings and notes do not turn an accepted parse into a failure.
      def success? : Bool
        accepted? && @diagnostics.none? do |diagnostic|
          diagnostic.severity.error? || diagnostic.severity.bug?
        end
      end

      def render_diagnostics(
        file_name : String = Diagnostics::DEFAULT_FILE_NAME,
        config : Codespan::Reporting::Term::Config = Codespan::Reporting::Term::Config.default,
      ) : String
        Diagnostics.render(@diagnostics, @diagnostic_source, file_name, config)
      end

      def emit_diagnostics(
        io : IO,
        file_name : String = Diagnostics::DEFAULT_FILE_NAME,
        config : Codespan::Reporting::Term::Config = Codespan::Reporting::Term::Config.default,
      ) : Nil
        Diagnostics.emit(io, @diagnostics, @diagnostic_source, file_name, config)
      end
    end
  end
end
