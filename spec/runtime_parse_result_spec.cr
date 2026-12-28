require "./spec_helper"

describe Lrama::Runtime::ParseResult do
  it "preserves false as a successful value" do
    result = Lrama::Runtime::ParseResult.new(0, false, [] of Codespan::Reporting::Diagnostic)
    result.accepted?.should be_true
    result.success?.should be_true
    result.value.should be_false
  end

  it "distinguishes recovered acceptance from error-free success" do
    [Codespan::Reporting::Diagnostic.error, Codespan::Reporting::Diagnostic.bug].each do |diagnostic|
      result = Lrama::Runtime::ParseResult.new(0, 42, [diagnostic])
      result.accepted?.should be_true
      result.success?.should be_false
      result.value.should eq(42)
    end
  end

  it "allows warnings, notes and help on successful parses" do
    diagnostics = [Codespan::Reporting::Diagnostic.warning, Codespan::Reporting::Diagnostic.note, Codespan::Reporting::Diagnostic.help]
    result = Lrama::Runtime::ParseResult.new(0, nil, diagnostics)
    result.success?.should be_true
    result.diagnostics.size.should eq(3)
  end

  it "uses the parse status even when no diagnostic was recorded" do
    result = Lrama::Runtime::ParseResult.new(1, nil, [] of Codespan::Reporting::Diagnostic)
    result.accepted?.should be_false
    result.success?.should be_false
  end

  it "copies diagnostic containers in both directions" do
    original = Codespan::Reporting::Diagnostic.error.with_message("bad input")
      .with_label(Codespan::Reporting::Label.primary(0, 0...1))
      .with_note("original")
    diagnostics = [original]
    result = Lrama::Runtime::ParseResult.new(1, nil, diagnostics)
    diagnostics.clear
    original.notes << "later"
    original.labels.clear
    result.diagnostics.size.should eq(1)
    result.diagnostics.first.notes.should eq(["original"])
    result.diagnostics.first.labels.size.should eq(1)
    result.diagnostics.first.notes.clear
    result.diagnostics.first.labels << Codespan::Reporting::Label.secondary(0, 1...2)
    original.notes.should eq(["original", "later"])
    original.labels.should be_empty
  end

  it "retains semantic object identity" do
    value = [42]
    result = Lrama::Runtime::ParseResult.new(0, value, [] of Codespan::Reporting::Diagnostic)
    result.value.should be(value)
  end

  it "renders and emits diagnostics from its captured source" do
    diagnostic = Codespan::Reporting::Diagnostic.error.with_message("bad input")
      .with_label(Codespan::Reporting::Label.primary(0, 2...3))
    result = Lrama::Runtime::ParseResult.new(1, nil, [diagnostic], "a\n?")
    rendered = result.render_diagnostics("saved.txt")
    rendered.should contain("saved.txt:2:1")
    rendered.should contain("bad input")
    output = IO::Memory.new
    result.emit_diagnostics(output, "saved.txt")
    output.to_s.should eq(rendered)
    config = Codespan::Reporting::Term::Config.new(
      display_style: Codespan::Reporting::Term::DisplayStyle::Short
    )
    result.render_diagnostics("saved.txt", config).should eq(
      Lrama::Runtime::Diagnostics.render([diagnostic], "a\n?", "saved.txt", config)
    )
  end

  it "renders diagnostics without source text" do
    diagnostic = Codespan::Reporting::Diagnostic.error.with_message("no source")
    result = Lrama::Runtime::ParseResult.new(1, nil, [diagnostic])
    result.render_diagnostics.should contain("no source")
    result.diagnostic_source.should be_nil
  end
end
