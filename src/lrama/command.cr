require "./diagram"
require "./generator/crystal"
require "./grammar_parser"
require "./lexer"
require "./logger"
require "./option_parser"
require "./options"
require "./profiler"
require "./reporter"
require "./states"
require "./stdlib"
require "./table_builder"
require "./tracer"
require "./warnings"

module Lrama
  class Command
    LRAMA_LIB        = File.realpath(__DIR__)
    STDLIB_FILE_PATH = File.join(LRAMA_LIB, "grammar", "stdlib.y")

    def initialize(argv : Array(String), @stdout : IO = STDOUT, @stderr : IO = STDERR)
      @logger = Logger.new(@stderr)
      @options = OptionParser.parse(argv)
      @tracer = Tracer.new(@stderr, @options.trace_opts || {} of Symbol => Bool)
      @reporter = Reporter.new(@options.report_opts || {} of Symbol => Bool)
      @warnings = Warnings.new(@logger, @options.warnings?)
    end

    def initialize(options : Options, @stdout : IO = STDOUT, @stderr : IO = STDERR)
      @options = options
      @logger = Logger.new(@stderr)
      @tracer = Tracer.new(@stderr, @options.trace_opts || {} of Symbol => Bool)
      @reporter = Reporter.new(@options.report_opts || {} of Symbol => Bool)
      @warnings = Warnings.new(@logger, @options.warnings?)
    end

    def run
      Profiler.run(@options.profile_opts, @stderr) do
        execute_command_workflow
      end
    end

    private def execute_command_workflow
      @tracer.enable_duration
      text = read_input
      grammar = build_grammar(text)
      if @options.header?
        raise "Header output (-d/-H) is not supported for Crystal output. Use the generated parser constants instead."
      end
      states, tables = compute_status(grammar)
      render_reports(states) if @options.report_file
      @tracer.trace(grammar)
      render_diagram(grammar)
      states.validate!(@logger)
      render_output(tables, grammar)
      @warnings.warn(grammar, states)
    end

    private def read_input : String
      text = @options.y.gets_to_end
      @options.y.close unless @options.y.same?(STDIN)
      text
    end

    private def build_grammar(text : String) : Grammar
      grammar_file = Lexer::GrammarFile.new(@options.grammar_file, text)
      if File.extname(@options.grammar_file) == ".crg"
        define = @options.define.dup
        unless define.has_key?("native.require")
          define["native.require"] = default_runtime_require
        end
        ast = Crg::Parser.new(grammar_file).parse
        grammar = Crg::Lowerer.new(ast, grammar_file, define, @options.locations?).lower
        prepare_grammar(grammar)
        return grammar
      end
      grammar = GrammarParser.new(Lexer.new(grammar_file), @options.locations?, @options.define).parse
      merge_stdlib(grammar)
      prepare_grammar(grammar)
      grammar
    end

    private def default_runtime_require : String
      runtime = Path.new(File.join(LRAMA_LIB, "runtime"))
      base = Path.new(File.dirname(File.expand_path(@options.outfile)))
      runtime.relative_to(base).to_s
    end

    private def format_error_message(message : String) : String
      return message unless STDERR.tty?

      message.gsub(/[^\n]+/) { |line| "\e[1m#{line}\e[m" }
    end

    private def merge_stdlib(grammar : Grammar)
      Stdlib.merge_into(grammar)
    end

    private def prepare_grammar(grammar : Grammar)
      grammar.prepare
      grammar.validate!
    end

    private def compute_status(grammar : Grammar)
      states = States.new(grammar, @tracer)
      states.compute
      if grammar.pslr_defined?
        states.compute_pslr
      elsif grammar.ielr_defined?
        states.compute_ielr
      end
      tables = TableBuilder.new(states, grammar).to_tables
      {states, tables}
    end

    private def render_reports(states : States)
      File.open(@options.report_file || raise("Report file missing"), "w+") do |file|
        @reporter.report(file, states)
      end
    end

    private def render_diagram(grammar : Grammar)
      return unless @options.diagram?

      File.open(@options.diagram_file, "w+") do |file|
        Diagram.render(io: file, grammar: grammar)
      end
    end

    private def render_output(tables : Generator::Crystal::Tables, grammar : Grammar)
      class_name = semantic_parser_class_name(@options.outfile, grammar)
      output = IO::Memory.new
      Generator::Crystal.new(
        grammar,
        tables,
        class_name,
        @options.error_recovery?,
        @options.skeleton,
        @options.cst?
      ).render(output)
      File.write(@options.outfile, output.to_s)
    end

    private def semantic_parser_class_name(output_path : String, grammar : Grammar) : String
      name = parser_class_name(output_path)
      types = grammar.symbols.compact_map(&.tag).map(&.member)
      has_lexer = grammar.lexer_spec.try { |spec| !spec.rules.empty? } || false
      loop do
        generated_names = [name, "#{name}SemanticTypes"]
        if has_lexer
          generated_names << "#{name}Lexer" << "#{name}LogosToken"
        end
        return name unless types.any? { |type| generated_names.includes?(type) }
        name = "Parser#{name}"
      end
    end

    private def parser_class_name(output_path : String) : String
      base = File.basename(output_path, File.extname(output_path))
      parts = base.split(/[^A-Za-z0-9]+/).reject(&.empty?)
      name = parts.map(&.capitalize).join
      return "Parser" if name.empty?
      # Stable across grammar frontends and generated lexer backends.
      # spec-command-class-names checks the runtime namespace against this policy.
      case name
      when "ARGF", "ARGV", "AlwaysInline", "ArgumentError", "Array", "Atomic",
           "Base64", "Bool", "Box", "Bytes", "CallConvention", "Channel",
           "Char", "Class", "Codespan", "Comparable", "Crystal", "Deprecated",
           "Deque", "Dir", "DivisionByZeroError", "ENV", "EOL", "Enum",
           "Enumerable", "Errno", "Exception", "Experimental", "Extern", "Fiber",
           "File", "Flags", "Float", "Float32", "Float64", "GC",
           "Hash", "IO", "IndexError", "Indexable", "Int", "Int128",
           "Int16", "Int32", "Int64", "Int8", "Intrinsics", "InvalidByteSequenceError",
           "Iterable", "Iterator", "JSON", "KeyError", "LLVM", "LibByteSearchNative",
           "LibC", "LibCrystalMain", "LibGC", "LibIntrinsics", "LibM", "LibPCRE2",
           "LibTeddyNative", "LibUnwind", "Link", "Logos", "Lrama", "Math",
           "Mutex", "Naked", "NamedTuple", "Nil", "NilAssertionError", "NoInline",
           "NoReturn", "NotImplementedError", "Number", "Object", "OverflowError", "Packed",
           "Path", "Pointer", "PrettyPrint", "Primitive", "Proc", "Process",
           "Raises", "Random", "Range", "Reference", "ReferenceStorage", "Regex",
           "ReturnsTwice", "RuntimeError", "STDERR", "STDIN", "STDOUT", "Set",
           "Signal", "Slice", "StaticArray", "Steppable", "String", "StringPool",
           "Struct", "Symbol", "Sync", "System", "SystemError", "TargetFeature",
           "Termios", "Thread", "ThreadLocal", "Time", "Tuple", "TypeCastError",
           "UInt128", "UInt16", "UInt32", "UInt64", "UInt8", "Unicode",
           "Union", "VaList", "Value", "Void", "WasiError", "WinError"
        "Parser#{name}"
      else
        name[0].ascii_number? ? "Parser#{name}" : name
      end
    end
  end
end
