require "json"
require "../../src/lrama"

module VendorCurrentObservation
  class TraceIO < IO
    getter writes = [] of String
    @buffer = IO::Memory.new

    def read(slice : Bytes) : Int32
      0
    end

    def write(slice : Bytes) : Nil
      @writes << String.new(slice)
      @buffer.write(slice)
    end

    def to_s(io : IO) : Nil
      io << @buffer.to_s
    end
  end

  def self.site(value : Lrama::Lexer::Location?) : JSON::Any
    return JSON.parse("null") unless value
    JSON.parse([value.grammar_file.path, value.first_line, value.first_column, value.last_line, value.last_column, value.generate_error_message("declaration").chomp].to_json)
  end

  def self.grammar(text : String)
    Lrama::GrammarParser.new(Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("current.y", text))).parse
  end

  def self.constructor(entry : JSON::Any) : JSON::Any
    file = Lrama::Lexer::GrammarFile.new("current.y", entry["site_text"]?.try(&.as_s) || "expr")
    coordinates = (entry["site_coords"]? || JSON.parse("[1,0,1,4]")).as_a.map(&.as_i)
    location = Lrama::Lexer::Location.new(file, coordinates[0], coordinates[1], coordinates[2], coordinates[3])
    kind = case entry["id_kind"]?.try(&.as_s) || "ident"
           when "ident"  then :ident
           when "char"   then :char
           when "string" then :string
           else               raise "Unknown id kind"
           end
    id = Lrama::Grammar::Symbol::Id.new(name: entry["id"]?.try(&.as_s) || "expr", kind: kind)
    tag_text = entry.as_h.has_key?("tag") ? entry["tag"].as_s? : "<i>"
    tag = tag_text ? Lrama::Lexer::Token::Tag.new(tag_text, location) : nil
    plain = Lrama::Grammar::Type.new(id: id, tag: tag)
    {% if Lrama::Grammar::Type.has_method?(:location) %}
      explicit = Lrama::Grammar::Type.new(id: id, tag: tag, location: location)
      JSON.parse({available: true, location: site(explicit.location), id_same: explicit.id.same?(id), tag_same: tag ? explicit.tag.try(&.same?(tag)) : explicit.tag.nil?, location_same: explicit.location.try(&.same?(location)), default_nil: plain.location.nil?, explicit_nil: Lrama::Grammar::Type.new(id: id, tag: nil, location: nil).location.nil?, equal_ignoring_location: explicit == plain}.to_json)
    {% else %}
      JSON.parse({available: false}.to_json)
    {% end %}
  end

  def self.types(entry : JSON::Any) : JSON::Any
    parsed = grammar(entry["text"].as_s)
    parsed.prepare if entry["prepare"]?.try(&.as_bool)
    rows = parsed.types.map do |type|
      location = JSON.parse("null")
      {% if Lrama::Grammar::Type.has_method?(:location) %}
        location = site(type.location)
      {% else %}
        location = JSON.parse(%("missing-location-api"))
      {% end %}
      [type.id.name, type.id.kind.to_s, type.tag.try(&.s_value), location]
    end
    JSON.parse(rows.to_json)
  end

  def self.trace(entry : JSON::Any) : JSON::Any
    parsed = grammar(entry["text"].as_s)
    parsed.prepare
    output = TraceIO.new
    rules = entry["rules"]?.try(&.as_bool) || false
    tracer = if entry["via"]?.try(&.as_s) == "wrapper"
               options = {:rules => rules}
               options[:only_explicit] = entry["enabled"].as_bool if entry.as_h.has_key?("enabled")
               Lrama::Tracer.new(output, options)
             elsif entry.as_h.has_key?("enabled")
               Lrama::Tracer::OnlyExplicitRules.new(output, only_explicit: entry["enabled"].as_bool, rules: rules, ignored: true)
             else
               Lrama::Tracer::OnlyExplicitRules.new(output, rules: rules, ignored: true)
             end
    (entry["repeat"]?.try(&.as_i) || 1).times { tracer.trace(parsed) }
    if entry["chunks"]?.try(&.as_bool)
      JSON.parse({text: output.to_s, writes: output.writes}.to_json)
    else
      JSON.parse(output.to_s.to_json)
    end
  end

  def self.observe(entry : JSON::Any) : JSON::Any
    value = case entry["kind"].as_s
            when "constructor" then constructor(entry)
            when "types"       then types(entry)
            when "trace"       then trace(entry)
            else                    raise "Unknown case kind"
            end
    JSON.parse({name: entry["name"], kind: entry["kind"], value: value}.to_json)
  end
end
