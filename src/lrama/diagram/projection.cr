require "xml"
require "./railroad"

module Lrama
  class Diagram
    class Railroad
      # Snapshot of a rule RHS; native SVG layout stays in Railroad.
      abstract class Node
        def child_nodes : Array(Node)
          [] of Node
        end

        def leaves : Array(Leaf)
          child_nodes.flat_map(&.leaves)
        end

        def symbols : Array(Lrama::Grammar::Symbol)
          leaves.map do |leaf|
            Lrama::Grammar::Symbol.new(id: Lrama::Grammar::Symbol::Id.new(name: leaf.text, kind: :ident), term: leaf.term?)
          end
        end

        def render(name : String = "rule", ids = {} of String => String) : String
          Railroad.new(name, [symbols], ids).render
        end
      end

      abstract class Leaf < Node
        getter text : String

        def initialize(@text : String)
        end

        abstract def term? : Bool

        def leaves : Array(Leaf)
          [self] of Leaf
        end
      end

      class Terminal < Leaf
        def term? : Bool
          true
        end

        def to_s(io : IO) : Nil
          io << "Terminal(" << text << ", href=, title=, cls=)"
        end
      end

      class NonTerminal < Leaf
        def term? : Bool
          false
        end

        def to_s(io : IO) : Nil
          io << "NonTerminal(" << text << ", href=, title=, cls=)"
        end
      end

      class Skip < Node
        def to_s(io : IO) : Nil
          io << "Skip()"
        end
      end

      class Sequence < Node
        def initialize(@items : Array(Node))
        end

        def child_nodes : Array(Node)
          @items
        end

        def to_s(io : IO) : Nil
          io << "Sequence("
          @items.join(io, ", ") { |item, output| item.to_s(output) }
          io << ')'
        end
      end
    end
  end
end
