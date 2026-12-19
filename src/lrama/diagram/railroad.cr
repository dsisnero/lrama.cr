module Lrama
  class Diagram
    # Native SVG layout for ordered alternatives, including epsilon rails.
    class Railroad
      def initialize(@name : String, @branches : Array(Array(Grammar::Symbol)), @ids : Hash(String, String))
      end

      def render : String
        width = @branches.max_of? { |branch| branch.sum { |symbol| symbol_width(symbol) + 20 } } || 0
        width = Math.max(120, width + 100)
        height = Math.max(50, @branches.size * 50)
        XML.build_fragment do |xml|
          xml.element("svg", {"xmlns" => "http://www.w3.org/2000/svg", "class" => "railroad-diagram",
                              "viewBox" => "0 0 #{width} #{height}", "width" => width.to_s, "height" => height.to_s,
                              "role" => "img", "aria-label" => "#{@name} syntax diagram"}) do
            xml.element("title") { xml.text("#{@name} syntax diagram") }
            rails(xml, width)
            @branches.each_with_index do |branch, index|
              sequence(xml, branch, index * 50 + 25, width)
            end
          end
        end
      end

      private def rails(xml : XML::Builder, width : Int32) : Nil
        last_y = Math.max(25, (@branches.size - 1) * 50 + 25)
        path(xml, "M10 25 H30 V#{last_y} M#{width - 30} #{last_y} V25 H#{width - 10}")
        xml.element("circle", cx: "10", cy: "25", r: "3")
        xml.element("circle", cx: (width - 10).to_s, cy: "25", r: "3")
      end

      private def sequence(xml : XML::Builder, branch : Array(Grammar::Symbol), y : Int32, width : Int32) : Nil
        x = 50
        path(xml, "M30 #{y} H#{x}")
        branch.each do |symbol|
          box(xml, symbol, x, y)
          x += symbol_width(symbol)
          path(xml, "M#{x} #{y} h20")
          x += 20
        end
        path(xml, "M#{x} #{y} H#{width - 30}")
      end

      private def box(xml : XML::Builder, symbol : Grammar::Symbol, x : Int32, y : Int32) : Nil
        xml.element("g", {"class" => symbol.term? ? "terminal" : "non-terminal"}) do
          if !symbol.term? && (id = @ids[symbol.name]?)
            xml.element("a", href: "##{id}") { label(xml, symbol, x, y) }
          else
            label(xml, symbol, x, y)
          end
        end
      end

      private def label(xml : XML::Builder, symbol : Grammar::Symbol, x : Int32, y : Int32) : Nil
        width = symbol_width(symbol)
        xml.element("rect", x: x.to_s, y: (y - 14).to_s, width: width.to_s, height: "28", rx: symbol.term? ? "10" : "3")
        xml.element("text", x: (x + width // 2).to_s, y: (y + 5).to_s) { xml.text(symbol.name) }
      end

      private def symbol_width(symbol : Grammar::Symbol) : Int32
        symbol.name.size * 8 + 24
      end

      private def path(xml : XML::Builder, data : String) : Nil
        xml.element("path", d: data)
      end
    end
  end
end
