module Lrama
  class CLI
    def self.run(args = ARGV, io = STDOUT, err = STDERR)
      option_parser = Lrama::OptionParser.new
      begin
        options = option_parser.parse(args)
      rescue ex : ::OptionParser::InvalidOption | ::OptionParser::MissingOption | Lrama::OptionParser::OptionError
        err.puts ex.message
        err.puts option_parser
        return 1
      end

      begin
        Profiler.run(options.profile_opts, err) do
          text = options.y.gets_to_end
          options.y.close unless options.y == STDIN

          grammar_file = Lexer::GrammarFile.new(options.grammar_file, text)
          grammar = GrammarParser.new(Lexer.new(grammar_file), options.locations?, options.define).parse
          Stdlib.merge_into(grammar)
          grammar.prepare
          grammar.validate!
          if options.header?
            raise "Header output (-d/-H) is not supported for Crystal output. Use the generated parser constants instead."
          end

          tracer = Tracer.new(err, options.trace_opts || {} of Symbol => Bool)
          tracer.enable_duration
          states = States.new(grammar, tracer)
          states.compute
          states.compute_ielr if grammar.ielr_defined?

          if report_file = options.report_file
            reporter = Reporter.new(options.report_opts || {} of Symbol => Bool)
            File.open(report_file, "w+") do |file|
              reporter.report(file, states)
            end
          end

          tracer.trace(grammar)

          if options.diagram?
            File.open(options.diagram_file, "w+") do |file|
              Diagram.render(io: file, grammar: grammar)
            end
          end

          logger = Logger.new(err)
          states.validate!(logger)

          tables = TableBuilder.new(states, grammar).to_tables
          class_name = parser_class_name(options.outfile)
          output = IO::Memory.new
          Generator::Crystal.new(
            grammar,
            tables,
            class_name,
            options.error_recovery?,
            options.skeleton,
            options.cst?
          ).render(output)
          File.write(options.outfile, output.to_s)

          warnings = Warnings.new(logger, options.warnings?)
          warnings.warn(grammar, states)
        end
      rescue States::ConflictError
        return 1
      rescue ex
        err.puts ex.message
        return 1
      end

      0
    end

    private def self.parser_class_name(output_path : String)
      base = File.basename(output_path, File.extname(output_path))
      parts = base.split(/[^A-Za-z0-9]+/).reject(&.empty?)
      name = parts.map(&.capitalize).join
      name.empty? ? "Parser" : name
    end
  end
end
