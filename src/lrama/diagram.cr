require "xml"

module Lrama
  class Diagram
    DEFAULT_STYLE = <<-CSS
      * {
        color: #333333;
      }
      svg.railroad-diagram {
        background-color: white;
      }
      svg.railroad-diagram path {
        stroke-width: 3;
        stroke: black;
        fill: rgba(0, 0, 0, 0);
      }
      svg.railroad-diagram text {
        font: bold 14px monospace;
        text-anchor: middle;
      }
      svg.railroad-diagram text.label {
        text-anchor: start;
      }
      svg.railroad-diagram text.comment {
        font: italic 12px monospace;
      }
      svg.railroad-diagram rect {
        stroke-width: 3;
        stroke: #333333;
        fill: hsl(120, 100%, 90%);
      }
      svg.railroad-diagram path {
        stroke: #333333;
      }
      svg.railroad-diagram .terminal rect {
        fill: hsl(190, 100%, 83%);
      }
      svg.railroad-diagram .non-terminal rect {
        fill: hsl(223, 100%, 83%);
      }
      svg.railroad-diagram rect.group-box {
        stroke: gray;
        stroke-dasharray: 10 5;
        fill: none;
      }
      CSS

    def self.render(io : IO, grammar : Grammar, template_name : String = "diagram/diagram.html")
      new(io: io, grammar: grammar, template_name: template_name).render
    end

    def initialize(@io : IO, @grammar : Grammar, template_name : String = "diagram/diagram.html")
    end

    # Scoped native section data; SVG geometry uses the native renderer.
    alias Section = NamedTuple(name: String, id: String, svg: String, referenced_by: Array(String))

    def render : Nil
      @io << "<!DOCTYPE html>\n<html lang=\"en\">\n<head>\n"
      @io << "<meta charset=\"utf-8\"><meta name=\"viewport\" content=\"width=device-width, initial-scale=1\">\n"
      @io << "<title>Lrama syntax diagrams</title>\n<style>\n" << default_style
      @io << "body { margin: 2rem; font-family: sans-serif; }\n"
      @io << "section { margin-bottom: 3rem; scroll-margin-top: 1rem; }\n"
      @io << ".diagram { overflow-x: auto; } svg { max-width: 100%; height: auto; }\n"
      @io << "svg a:hover rect { fill: hsl(60, 100%, 83%); }\n</style>\n</head>\n<body>\n"
      @io << "<h1>Lrama syntax diagrams</h1>\n" << diagrams << "</body>\n</html>\n"
    end

    def default_style : String
      DEFAULT_STYLE
    end

    def linked_sections : Array(Section)
      actions = @grammar.rules.select(&.original_rule).compact_map(&.lhs)
      groups = @grammar.rules.reject do |rule|
        rule.original_rule || Crg::Synthetic.rule?(rule)
      end.group_by do |rule|
        (rule.lhs || raise "Diagram rule has no resolved LHS").name
      end
      ids = section_ids(groups.keys)
      alternatives = groups.transform_values do |rules|
        rules.map do |rule|
          diagram_rule = rule.dup
          diagram_rule.rhs = rule.rhs!.reject do |symbol|
            actions.includes?(symbol) || Crg::Synthetic.symbol?(symbol)
          end
          diagram_rule.to_diagrams
        end
      end
      groups.keys.map do |name|
        references = alternatives.select do |_, branches|
          branches.any? { |branch| branch.leaves.any? { |leaf| !leaf.term? && leaf.text == name } }
        end.keys
        {name: name, id: ids[name], svg: Railroad.new(name, alternatives[name].map(&.symbols), ids).render,
         referenced_by: references}
      end
    end

    # Compatibility HTML view, now using the same linked sections as render.
    def diagrams : String
      sections = linked_sections
      ids = sections.to_h { |section| {section[:name], section[:id]} }
      String.build do |io|
        sections.each do |section|
          io << "<section id=\"#{section[:id]}\">\n"
          io << "<h2 class=\"diagram-header\">#{escape_html(section[:name])}</h2>\n"
          io << "<div class=\"diagram\">#{section[:svg]}</div>\n"
          unless section[:referenced_by].empty?
            io << "<p>Referenced by: "
            section[:referenced_by].each do |name|
              io << "<a href=\"##{ids[name]}\">#{escape_html(name)}</a> "
            end
            io << "</p>\n"
          end
          io << "</section>\n"
        end
      end
    end

    private def section_ids(names : Array(String)) : Hash(String, String)
      used = Set(String).new
      names.to_h do |name|
        slug = name.downcase.gsub(/[^a-z0-9]+/, "-").strip('-')
        slug = "rule" if slug.empty?
        base = "rule-#{slug}"
        id = base
        suffix = 1
        until used.add?(id)
          suffix += 1
          id = "#{base}-#{suffix}"
        end
        {name, id}
      end
    end

    private def escape_html(text : String) : String
      text.gsub("&", "&amp;").gsub("<", "&lt;").gsub(">", "&gt;")
        .gsub("\"", "&quot;").gsub("'", "&#39;")
    end
  end
end

require "./diagram/railroad"
