require "./spec_helper"
require "../examples/ical_parser"

private def parse_ical(input : String, strict : Bool = false)
  context = IcalParseContext.new
  options = IcalParseOptions.new(strict: strict)
  parser = IcalParser.new(context, options)
  lexer = IcalParserLexer.new(input, context, "spec")
  status = parser.parse(lexer)
  {status, context, parser}
end

private def ical_document(context : IcalParseContext) : IcalDocument
  context.document || raise "Missing parsed document"
end

private def ical_calendar(body : String, strict : Bool = false)
  input = ["BEGIN:VCALENDAR", "VERSION:2.0", "PRODID:-//Lrama//Spec//EN", body, "END:VCALENDAR", ""].join("\r\n")
  parse_ical(input, strict)
end

describe "iCalendar example parser" do
  it "parses the sample calendar with typed AST, locations, params and hooks" do
    input = File.read(File.join(__DIR__, "..", "examples", "ical_input.ics"))
    status, context, parser = parse_ical(input, strict: true)

    status.should eq(0)
    context.errors.should be_empty
    parser.diagnostics.should be_empty
    context.initial_actions.should eq(1)
    context.shifts.should be > 0
    context.reductions.should be > 0
    context.popped_states.should eq(0)

    document = ical_document(context)
    document.calendars.size.should eq(1)
    events = document.find_components("VEVENT")
    events.size.should eq(2)

    event = events.first
    event.name_location.try(&.first_line).should eq(7)
    event.location.should_not be_nil
    event.property_value("UID").should eq("demo-1@lrama.example")
    event.property_value("DTSTART").should eq("20260115T090000")
    event.property("DTSTART").try(&.parameter("TZID")).try(&.values).should eq(["America/New_York"])
    event.property_value("SUMMARY").should eq("Lrama advanced features demo, planning meeting")
    event.property_value("DESCRIPTION").should eq("Line one\nLine two with escaped semicolon; and comma,")
    event.property_value("GEO").should eq("37.386013;-122.082932")
    event.property_value("RRULE").should eq("FREQ=WEEKLY;BYDAY=MO,WE;COUNT=10")

    attendee = event.property("ATTENDEE") || raise "Missing ATTENDEE property"
    attendee.parameter("CN").try(&.values).should eq(["Doe, Jane"])
    attendee.parameter("ROLE").try(&.values).should eq(["REQ-PARTICIPANT"])
    attendee.value.should eq("mailto:jane@example.com")

    alarm = event.components.find { |component| component.name == "VALARM" } || raise "Missing VALARM component"
    alarm.property_value("ACTION").should eq("DISPLAY")
    alarm.property_value("TRIGGER").should eq("-PT15M")

    folded = events.last
    folded.property_value("SUMMARY").should eq("Folded summary that continues on the next line")
    folded.property_values("X-LRAMA-EXPR").should eq(["14", "512", "-4"])
  end

  it "preserves literal quotes and backslashes in text values" do
    input = [
      "BEGIN:VCALENDAR",
      "VERSION:2.0",
      "PRODID:-//Lrama//Quote//EN",
      "SUMMARY:He said \"hello\" and 5\" tail\\",
      "END:VCALENDAR",
      "",
    ].join("\r\n")
    status, context, _parser = parse_ical(input)

    status.should eq(0)
    context.errors.should be_empty
    calendar = ical_document(context).calendars.first
    calendar.property_value("SUMMARY").should eq("He said \"hello\" and 5\" tail\\")
  end

  it "recovers from malformed content lines and mismatched component names" do
    input = File.read(File.join(__DIR__, "..", "examples", "ical_invalid.ics"))
    status, context, parser = parse_ical(input)

    status.should eq(0)
    parser.diagnostics.size.should be > 0
    context.recovered_errors.should eq(1)
    messages = context.errors.map(&.message)
    messages.should contain("syntax error")
    messages.any?(&.includes?("closed by VTODO")).should be_true

    diagnostic = parser.diagnostics.first
    diagnostic.labels.size.should eq(1)
    range = diagnostic.labels.first.range
    input.byte_slice(range.begin, range.end - range.begin).should eq("123 NOT A VALID CONTENT LINE")
    parser.render_diagnostics("examples/ical_invalid.ics").should contain("unexpected TEXT")

    event = ical_document(context).find_components("VEVENT").first
    event.property_value("SUMMARY").should eq("Recovered event")
  end

  it "uses typed %error-token values when repairing missing expression input" do
    input = [
      "BEGIN:VCALENDAR",
      "VERSION:2.0",
      "PRODID:-//Lrama//Repair//EN",
      "BEGIN:VEVENT",
      "UID:repair@example.com",
      "DTSTAMP:20260101T000000Z",
      "X-LRAMA-EXPR:",
      "SUMMARY:after repair",
      "END:VEVENT",
      "END:VCALENDAR",
      "",
    ].join("\r\n")
    status, context, _parser = parse_ical(input)

    status.should eq(0)
    event = ical_document(context).find_components("VEVENT").first
    event.property_values("X-LRAMA-EXPR").should eq(["1"])
    event.property_value("SUMMARY").should eq("after repair")
    context.errors.size.should eq(1)
    context.errors.first.format.should contain("expected=INTEGER|MINUS|LPAREN")
  end

  it "resolves arithmetic precedence, associativity and %prec" do
    expressions = [
      "X-LRAMA-EXPR:8/2*3",
      "X-LRAMA-EXPR:10-2-3",
      "X-LRAMA-EXPR:2^3^2",
      "X-LRAMA-EXPR:-2^2",
      "X-LRAMA-EXPR:(2+3)*4",
      "X-LRAMA-EXPR:10%4",
    ].join("\r\n")
    status, context, _parser = ical_calendar(expressions)

    status.should eq(0)
    context.errors.should be_empty
    event = ical_document(context).find_components("VCALENDAR").first
    event.property_values("X-LRAMA-EXPR").should eq(["12", "5", "512", "-4", "20", "2"])
  end

  it "rejects chained nonassociative comparisons" do
    status, context, _parser = ical_calendar("X-LRAMA-EXPR:1<2<3")

    status.should eq(0)
    context.errors.any?(&.format.includes?("token=LESS")).should be_true
  end

  it "applies strict semantic validation only when requested" do
    input = [
      "BEGIN:VCALENDAR",
      "BEGIN:VEVENT",
      "SUMMARY:Missing required properties",
      "END:VEVENT",
      "END:VCALENDAR",
      "",
    ].join("\r\n")
    status, lenient, _parser = parse_ical(input)
    status.should eq(0)
    lenient.errors.should be_empty

    status, strict, _parser = parse_ical(input, strict: true)
    status.should eq(0)
    messages = strict.errors.map(&.message)
    messages.should contain("VCALENDAR is missing required property VERSION")
    messages.should contain("VCALENDAR is missing required property PRODID")
    messages.should contain("VEVENT is missing required property UID")
    messages.should contain("VEVENT is missing required property DTSTAMP")
  end
end
