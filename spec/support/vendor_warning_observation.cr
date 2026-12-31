require "json"
require "../../src/lrama"

module VendorWarningObservation
  def self.observe(entry : JSON::Any) : JSON::Any
    value = if entry["kind"].as_s == "options"
              options = Lrama::OptionParser.new.parse(entry["args"].as_a.map(&.as_s) + ["-", "warning.y"])
              {% if Lrama::Options.has_method?(:warning_opts) %}
                {warnings: options.warnings?, options: options.warning_opts}
              {% else %}
                {warnings: options.warnings?, options: {} of Symbol => Bool}
              {% end %}
            else
              grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("warning.y", entry["text"].as_s))).parse
              grammar.prepare
              if entry["kind"].as_s == "provenance"
                {% if Lrama::Grammar::RuleBuilder.has_method?(:explicit_empty?) %}
                  {builders: grammar.rule_builders.map { |builder| {builder.explicit_empty?, builder.rhs.size} }, parameterized: grammar.parameterized_resolver.rules.map { |rule| rule.rhs.map(&.explicit_empty?) }}
                {% else %}
                  {available: false}
                {% end %}
              else
                output = IO::Memory.new
                logger = Lrama::Logger.new(output)
                if {"conflicts", "all"}.includes?(entry["kind"].as_s)
                  states = Lrama::States.new(grammar)
                  states.compute
                  if entry["kind"].as_s == "all"
                    options = {} of Symbol => Bool
                    if configured = entry["options"]?
                      options[:none] = configured["none"].as_bool
                    end
                    warnings = Lrama::Warnings.new(logger, entry["enabled"].as_bool, options)
                    {% if Lrama::Warnings.has_method?(:warn_inline_midrules) %}
                      warnings.warn_inline_midrules(grammar)
                    {% end %}
                    warnings.warn(grammar, states)
                  else
                    Lrama::Warnings::Conflicts.new(logger, entry["enabled"].as_bool, counterexamples: entry["counterexamples"]?.try(&.as_bool) || false).warn(states)
                  end
                else
                  Lrama::Warnings::ImplicitEmpty.new(logger, entry["enabled"].as_bool).warn(grammar)
                end
                output.to_s
              end
            end
    JSON.parse({name: entry["name"], value: value}.to_json)
  rescue ex
    raise ex unless entry["kind"].as_s == "options"
    JSON.parse({name: entry["name"], value: {error: ex.message}}.to_json)
  end
end
