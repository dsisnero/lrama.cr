module Lrama
  class Lexer
    module Token
      class UserCode < Base
        property tag : Tag?

        REFERENCE_PATTERN = /
            # $ references
            \$(#{Lexer::TAG_PATTERN})?(?:
              (\$)                            # $$, $<long>$
            | (\d+)                           # $1, $2, $<long>1
            | ([a-zA-Z_][a-zA-Z0-9_]*)        # $foo, $expr, $<long>program
            | \[([a-zA-Z_.][-a-zA-Z0-9_.]*)\] # $[expr.right], $[expr-right]
            )
          |
            # @ references
            @(?:
              (\$)                            # @$
            | (\d+)                           # @1
            | ([a-zA-Z_][a-zA-Z0-9_]*)        # @foo, @expr
            | \[([a-zA-Z_.][-a-zA-Z0-9_.]*)\] # @[expr.right], @[expr-right]
            )
          |
            # $: references
            \$:
            (?:
              (\$)                            # $:$
            | (\d+)                           # $:1
            | ([a-zA-Z_][a-zA-Z0-9_]*)        # $:foo, $:expr
            | \[([a-zA-Z_.][-a-zA-Z0-9_.]*)\] # $:[expr.right], $:[expr-right]
            )
        /x

        @references : Array(Grammar::Reference)?

        def references
          @references ||= build_references
        end

        def code
          s_value
        end

        private def build_references
          scanner = StringScanner.new(s_value)
          references = [] of Grammar::Reference
          scan_reference_code(scanner, references)
          references
        end

        private def scan_reference_code(scanner : StringScanner, references : Array(Grammar::Reference), interpolation : Bool = false)
          depth = 1
          until scanner.eos?
            if reference = scan_reference(scanner)
              references << reference
            elsif skip_reference_comment(scanner)
              # Comments cannot contribute references or interpolation braces.
            elsif skip_reference_heredoc(scanner)
              # Heredoc body text is literal and cannot contribute references.
            elsif scanner.skip('"')
              scan_quoted_references(scanner, '"', references)
            elsif scanner.skip('\'')
              scan_quoted_references(scanner, '\'', references)
            elsif interpolation && scanner.skip('{')
              depth += 1
            elsif interpolation && scanner.skip('}')
              depth -= 1
              return if depth == 0
            else
              scanner.skip(1)
            end
          end
        end

        private def skip_reference_comment(scanner : StringScanner) : Bool
          if scanner.skip("/*")
            scanner.skip_until("*/") || scanner.terminate
            return true
          end
          return true if scanner.skip(/\/\/(?:\\\r?\n|[^\n])*/)
          # Native Crystal actions also use hash comments. Interpolation markers
          # are handled inside double-quoted text before entering this scanner.
          if scanner.skip('#')
            scanner.skip_until('\n') || scanner.terminate
            return true
          end
          false
        end

        private def skip_reference_heredoc(scanner : StringScanner) : Bool
          return false unless scanner.check(/<<[-~]/) || scanner.check(/<<['"]/) || scanner.check(/<<[A-Z]/)
          return false unless scanner.scan(/<<([-~])?(['"]?)([A-Za-z_][A-Za-z0-9_]*)/)
          indented = !scanner[1]?.to_s.empty?
          quote = scanner[2]?.to_s
          delimiter = scanner[3]?.to_s
          scanner.skip(quote) unless quote.empty?
          scanner.skip_until(/\n/) || scanner.terminate
          loop do
            return true if scanner.eos?
            line = scanner.scan(/[^\n]*\n?/) || ""
            content = line.chomp
            return true if (indented ? content.strip : content) == delimiter
          end
        end

        private def scan_quoted_references(scanner : StringScanner, quote : ::Char, references : Array(Grammar::Reference))
          until scanner.eos?
            if scanner.skip('\\')
              scanner.skip(1)
            elsif scanner.skip(quote)
              return
            elsif quote == '"' && scanner.skip(%q(#{))
              scan_reference_code(scanner, references, interpolation: true)
            else
              scanner.skip(1)
            end
          end
        end

        private def scan_reference(scanner : StringScanner)
          start = scanner.offset
          return unless scanner.scan(REFERENCE_PATTERN)

          build_dollar_reference(scanner, start) ||
            build_at_reference(scanner, start) ||
            build_index_reference(scanner, start)
        end

        private def build_tag(raw_tag : String?)
          return unless raw_tag
          Lexer::Token::Tag.new(raw_tag)
        end

        private def build_dollar_reference(scanner : StringScanner, start : Int32)
          tag = build_tag(scanner[1]?)
          if scanner[2]? # $$, $<long>$
            return Grammar::Reference.new(
              type: :dollar,
              name: "$",
              ex_tag: tag,
              first_column: start,
              last_column: scanner.offset
            )
          end

          if value = scanner[3]? # $1, $2, $<long>1
            number = value.to_i
            return Grammar::Reference.new(
              type: :dollar,
              number: number,
              index: number,
              ex_tag: tag,
              first_column: start,
              last_column: scanner.offset
            )
          end

          if value = scanner[4]? # $foo, $expr, $<long>program
            return Grammar::Reference.new(
              type: :dollar,
              name: value,
              ex_tag: tag,
              first_column: start,
              last_column: scanner.offset
            )
          end

          if value = scanner[5]? # $[expr.right], $[expr-right], $<long>[expr.right]
            Grammar::Reference.new(
              type: :dollar,
              name: value,
              ex_tag: tag,
              first_column: start,
              last_column: scanner.offset
            )
          end
        end

        private def build_at_reference(scanner : StringScanner, start : Int32)
          if scanner[6]? # @$
            return Grammar::Reference.new(
              type: :at,
              name: "$",
              first_column: start,
              last_column: scanner.offset
            )
          end

          if value = scanner[7]? # @1
            number = value.to_i
            return Grammar::Reference.new(
              type: :at,
              number: number,
              index: number,
              first_column: start,
              last_column: scanner.offset
            )
          end

          if value = scanner[8]? # @foo, @expr
            return Grammar::Reference.new(
              type: :at,
              name: value,
              first_column: start,
              last_column: scanner.offset
            )
          end

          if value = scanner[9]? # @[expr.right], @[expr-right]
            Grammar::Reference.new(
              type: :at,
              name: value,
              first_column: start,
              last_column: scanner.offset
            )
          end
        end

        private def build_index_reference(scanner : StringScanner, start : Int32)
          if scanner[10]? # $:$
            return Grammar::Reference.new(
              type: :index,
              name: "$",
              first_column: start,
              last_column: scanner.offset
            )
          end

          if value = scanner[11]? # $:1
            number = value.to_i
            return Grammar::Reference.new(
              type: :index,
              number: number,
              index: number,
              first_column: start,
              last_column: scanner.offset
            )
          end

          if value = scanner[12]? # $:foo, $:expr
            return Grammar::Reference.new(
              type: :index,
              name: value,
              first_column: start,
              last_column: scanner.offset
            )
          end

          if value = scanner[13]? # $:[expr.right], $:[expr-right]
            Grammar::Reference.new(
              type: :index,
              name: value,
              first_column: start,
              last_column: scanner.offset
            )
          end
        end
      end
    end
  end
end
