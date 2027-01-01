.PHONY: lint test spec-logos spec-alys spec-precedence spec-crg spec-pslr-fixtures inventory inventory-preflight update help build install spec spec-all spec-provider spec-provider-record spec-interactive clean format docs build-examples update_lrama update_racc update_submodules samples-crystal-gen samples-crystal-build samples-crystal-run samples-crystal samples-ruby-gen samples-ruby-build samples-ruby-run samples-ruby samples-all run_benchmark run_benchmark_sql_logos run_vcard_sample run_vcard_rfc_sample

# Crystal cache for faster builds
export CRYSTAL_CACHE_DIR ?= $(PWD)/.crystal-cache

# Canonical installed tooling; override for a different skill installation.
PARITY_SKILL_DIR ?= $(HOME)/.agents/skills/cross-language-crystal-parity
PORT_PARSER ?= regex
export PORT_PARSER

# Example source files and their output binaries
EXAMPLE_SOURCES := $(shell find examples -name '*.cr')
EXAMPLE_BINARIES := $(EXAMPLE_SOURCES:.cr=)
SAMPLES := calc json sql parse
CRYSTAL_SAMPLE_DIR := samples
RUBY_SAMPLE_DIR := lrama/sample
TMP_DIR := temp
BENCH_REPORT := benchmarks/perf_latest.md
LOGOS_BENCH_REPORT := benchmarks/perf_sql_logos_latest.md

CRYSTAL_SAMPLE_PARSERS := $(SAMPLES:%=$(CRYSTAL_SAMPLE_DIR)/%_parser.cr)
CRYSTAL_SAMPLE_BINS := $(SAMPLES:%=$(TMP_DIR)/%_parser)
RUBY_SAMPLE_CS := $(SAMPLES:%=$(TMP_DIR)/%.c)
RUBY_SAMPLE_BINS := $(SAMPLES:%=$(TMP_DIR)/%_c)

# Build the library (check for errors)
build:
	shards build

install:
	GIT_CONFIG_GLOBAL=/dev/null shards install

update:
	GIT_CONFIG_GLOBAL=/dev/null shards update

update_lrama:
	git submodule update --remote --init lrama

update_racc:
	git submodule update --remote --init racc

update_submodules:
	git submodule update --remote --init lrama racc

# Quality gates operate only on maintained Crystal source and specs.
bin/ameba: shard.lock lib/ameba/src/cli.cr
	mkdir -p bin
	crystal build lib/ameba/src/cli.cr -o $@

lint: bin/ameba
	crystal tool format --check src spec
	./bin/ameba src spec

test: spec

# Exercise both Logos integrations using normal shard dependency resolution.
spec-logos:
	crystal spec -Duse_logos_lexer
	bash spec/integration/logos_generated_lexer.sh

spec-alys:
	bash spec/integration/alys_profile.sh

spec-precedence:
	python3 scripts/audit/precedence_contracts.py

.PHONY: spec-crg
spec-crg: spec-token-profile-correctness spec-error-reduction spec-error-witnesses-runtime spec-native-code-literals-runtime spec-pslr-runtime spec-product-smoke spec-parse-result
	bash spec/integration/crg_frontend.sh
	bash spec/integration/pslr_fixtures.sh

.PHONY: spec-parse-result
spec-parse-result:
	bash spec/integration/parse_result.sh

.PHONY: spec-product-smoke spec-product-matrix
spec-product-smoke:
	PYTHONDONTWRITEBYTECODE=1 python3 scripts/audit/product_qualification.py smoke
	bash spec/integration/sample_generation.sh
	bash spec/integration/example_snapshots.sh

spec-product-matrix:
	PYTHONDONTWRITEBYTECODE=1 python3 scripts/audit/product_qualification.py interactions
	PYTHONDONTWRITEBYTECODE=1 python3 scripts/audit/product_qualification.py boundaries

.PHONY: spec-pslr-fixtures
spec-pslr-fixtures:
	bash spec/integration/pslr_fixtures.sh

.PHONY: spec-identity
spec-identity:
	bash spec/integration/symbol_identity.sh

.PHONY: spec-counter
spec-counter:
	bash spec/integration/counter_bounds.sh

.PHONY: spec-actions
spec-actions:
	bash spec/integration/action_contracts.sh

.PHONY: spec-lowering
spec-lowering:
	bash spec/integration/rule_lowering.sh

.PHONY: spec-declarations
spec-declarations:
	bash spec/integration/declaration_nodes.sh

.PHONY: spec-terminals
spec-terminals:
	bash spec/integration/terminal_resolution.sh

.PHONY: spec-characters
spec-characters:
	bash spec/integration/character_codes.sh

.PHONY: spec-normalization
spec-normalization:
	bash spec/integration/precedence_normalization.sh

.PHONY: spec-params
spec-params:
	bash spec/integration/generator_params.sh

.PHONY: spec-strings
spec-strings:
	bash spec/integration/lexer_strings_tags.sh

.PHONY: spec-quoting
spec-quoting:
	bash spec/integration/action_reference_quoting.sh

.PHONY: spec-bodies
spec-bodies:
	bash spec/integration/action_body_lexing.sh

.PHONY: spec-trivia
spec-trivia:
	bash spec/integration/lexer_trivia.sh

.PHONY: spec-directives
spec-directives:
	bash spec/integration/lexer_directives.sh

.PHONY: spec-counterexample-contracts spec-sparse-rules spec-semantic-values spec-rule-code-projections spec-token-reference-metadata spec-declaration-syntax spec-integer-tokens spec-empty-tokens spec-synthetic-tags spec-type-registry spec-rule-builders spec-normalized-rules spec-feature-flags spec-parameterized-registry spec-parameterized-contracts spec-auxiliary-code spec-declaration-code spec-lexer-tokens spec-grammar-projections spec-source-locations spec-linked-diagrams spec-command-semantic-names spec-command-class-names spec-command-io spec-cli-lifecycle spec-cli-report porting-readiness porting-adoption porting-worklist inventory-legacy
spec-counterexample-contracts:
	bash spec/integration/counterexample_contracts.sh

spec-command-semantic-names:
	bash spec/integration/command_semantic_names.sh

spec-command-class-names:
	bash spec/integration/command_class_names.sh

spec-command-io:
	bash spec/integration/command_io_contracts.sh

spec-cli-lifecycle:
	bash spec/integration/cli_lifecycle.sh

spec-cli-report:
	bash spec/integration/cli_report_contracts.sh

spec-sparse-rules:
	bash spec/integration/sparse_rules.sh

spec-semantic-values:
	bash spec/integration/semantic_values.sh

spec-rule-code-projections:
	bash spec/integration/rule_code_projections.sh

spec-token-reference-metadata:
	bash spec/integration/token_reference_metadata.sh

spec-declaration-syntax:
	bash spec/integration/declaration_syntax.sh

spec-integer-tokens:
	bash spec/integration/integer_tokens.sh

spec-empty-tokens:
	bash spec/integration/empty_tokens.sh

spec-synthetic-tags:
	bash spec/integration/synthetic_tags.sh

spec-type-registry:
	bash spec/integration/type_registry.sh

spec-rule-builders:
	bash spec/integration/rule_builders.sh

spec-normalized-rules:
	bash spec/integration/normalized_rules.sh

spec-feature-flags:
	bash spec/integration/feature_flags.sh

spec-parameterized-registry:
	bash spec/integration/parameterized_registry.sh

spec-parameterized-contracts:
	bash spec/integration/parameterized_contracts.sh

spec-auxiliary-code:
	bash spec/integration/auxiliary_code.sh

spec-declaration-code:
	bash spec/integration/declaration_code.sh

spec-lexer-tokens:
	bash spec/integration/lexer_tokens.sh

spec-grammar-projections:
	bash spec/integration/grammar_projections.sh

spec-source-locations:
	bash spec/integration/source_locations.sh

spec-linked-diagrams:
	bash spec/integration/linked_diagrams.sh

porting-adoption: porting-readiness
	ruby scripts/audit/porting_adoption.rb

porting-worklist: inventory
	ruby scripts/porting.rb reconcile --typed --source-language ruby --include-tests --target-include src --rules plans/parity_rules.yml --out temp/porting/reconciliation > temp/porting/reconcile.json
	ruby scripts/porting.rb worklist --report temp/porting/reconciliation/report.json --limit 20

porting-readiness:
	ruby scripts/audit/porting_readiness.rb

.PHONY: spec-analysis-reports
spec-analysis-reports:
	bash spec/integration/analysis_reports.sh

.PHONY: spec-runtime-execution
spec-runtime-execution:
	bash spec/integration/runtime_execution.sh

.PHONY: spec-diagnostics
spec-diagnostics:
	bash spec/integration/diagnostics.sh

.PHONY: spec-empty-warnings
spec-empty-warnings:
	bash spec/integration/implicit_empty.sh

.PHONY: spec-mixed-warnings
spec-mixed-warnings:
	bash spec/integration/mixed_references.sh

.PHONY: spec-token-warnings
spec-token-warnings:
	bash spec/integration/token_redeclarations.sh

.PHONY: spec-table-actions
spec-table-actions:
	bash spec/integration/table_actions.sh

.PHONY: spec-read-follow
spec-read-follow:
	bash spec/integration/read_follow_sets.sh

.PHONY: spec-kernel-follows
spec-kernel-follows:
	bash spec/integration/kernel_follows.sh

.PHONY: spec-items
spec-items:
	bash spec/integration/state_items.sh

.PHONY: spec-aggregation
spec-aggregation:
	bash spec/integration/lookahead_aggregation.sh

.PHONY: spec-follow-bitmaps
spec-follow-bitmaps:
	bash spec/integration/follow_bitmaps.sh

.PHONY: spec-materialization
spec-materialization:
	bash spec/integration/state_materialization.sh

.PHONY: spec-origins
spec-origins:
	bash spec/integration/item_origins.sh

.PHONY: spec-annotations
spec-annotations:
	bash spec/integration/annotation_paths.sh

.PHONY: spec-transitions
spec-transitions:
	bash spec/integration/state_transitions.sh

.PHONY: spec-conflicts
spec-conflicts:
	bash spec/integration/conflict_counts.sh

.PHONY: spec-rule-values
spec-rule-values:
	bash spec/integration/rule_values.sh

inventory-preflight:
	ruby scripts/audit/porting_store_paths.rb
	ruby scripts/porting.rb preflight

.PHONY: spec-porting-store
spec-porting-store:
	ruby scripts/audit/porting_store_isolation.rb

# Bootstrap a missing local SQLite store; check discovery, references and committed export.
inventory: inventory-preflight spec-porting-store
	ruby scripts/porting.rb inventory

# Frozen migration provenance; never regenerate over the original decisions.
inventory-legacy:
	"$(PARITY_SKILL_DIR)/scripts/verify_skill_install.sh" . ruby "$(PORT_PARSER)"
	"$(PARITY_SKILL_DIR)/scripts/check_port_inventory.sh" . plans/inventory/ruby_port_inventory.tsv lrama ruby
	"$(PARITY_SKILL_DIR)/scripts/check_source_parity.sh" . plans/inventory/ruby_source_parity.tsv lrama ruby
	"$(PARITY_SKILL_DIR)/scripts/check_test_parity.sh" . plans/inventory/ruby_test_parity.tsv lrama ruby

# Run all tests (excluding interactive)
spec:
	crystal spec

# Run all tests including interactive
spec-all:
	crystal spec

# Format all Crystal files
format:
	crystal tool format src spec

# Generate documentation
docs:
	crystal docs src/lrama.cr

# Build all examples (output in examples/ directory)
build-examples: $(EXAMPLE_BINARIES)
	@echo "Built all examples in examples/"

examples/%: examples/%.cr
	crystal build $< -o $@

$(TMP_DIR):
	mkdir -p $(TMP_DIR)

samples-crystal-gen: $(CRYSTAL_SAMPLE_PARSERS)
	@echo "Generated Crystal sample parsers"

samples-crystal-build: $(TMP_DIR) $(CRYSTAL_SAMPLE_BINS)
	@echo "Built Crystal sample binaries"

samples-crystal-run: samples-crystal-build
	@printf "1\n1+2*3\n(1+2)*3\n" | $(TMP_DIR)/calc_parser
	@cat $(CRYSTAL_SAMPLE_DIR)/json_input.txt | $(TMP_DIR)/json_parser
	@printf '{"foo": invalid }' | $(TMP_DIR)/json_parser || true
	@cat $(CRYSTAL_SAMPLE_DIR)/sql_input.sql | $(TMP_DIR)/sql_parser
	@printf "2+3*4" | $(TMP_DIR)/parse_parser
	@echo "Ran Crystal sample binaries"

samples-crystal: samples-crystal-gen samples-crystal-build samples-crystal-run

$(CRYSTAL_SAMPLE_DIR)/%_parser.cr: $(CRYSTAL_SAMPLE_DIR)/%.y
	CRYSTAL_CACHE_DIR=$(CRYSTAL_CACHE_DIR) crystal run src/lrama/main.cr -- $< -o $@

$(TMP_DIR)/%_parser: $(CRYSTAL_SAMPLE_DIR)/%_parser.cr
	CRYSTAL_CACHE_DIR=$(CRYSTAL_CACHE_DIR) crystal build --release $< -o $@

samples-ruby-gen: $(RUBY_SAMPLE_CS)
	@echo "Generated Ruby C sample parsers"

samples-ruby-build: $(TMP_DIR) $(RUBY_SAMPLE_BINS)
	@echo "Built Ruby C sample binaries"

samples-ruby-run: samples-ruby-build
	@printf "1\n1+2*3\n(1+2)*3\n" | $(TMP_DIR)/calc_c
	@printf '{"foo": 42, "bar": [1, 2, 3], "baz": {"qux": true}}' | $(TMP_DIR)/json_c
	@printf '{"foo": invalid }' | $(TMP_DIR)/json_c || true
	@printf "SELECT id, name FROM users WHERE age > 18 AND age < 32;\n" | $(TMP_DIR)/sql_c
	@printf "2+3*4" | $(TMP_DIR)/parse_c
	@echo "Ran Ruby C sample binaries"

samples-ruby: samples-ruby-gen samples-ruby-build samples-ruby-run

$(TMP_DIR)/%.c: $(RUBY_SAMPLE_DIR)/%.y | $(TMP_DIR)
	ruby lrama/exe/lrama -d $< -o $@

$(TMP_DIR)/%_c: $(TMP_DIR)/%.c
	cc -Wall $< -I . -o $@

samples-all: samples-crystal samples-ruby

run_benchmark: $(TMP_DIR)
	@CRYSTAL_CACHE_DIR=$(CRYSTAL_CACHE_DIR) crystal run src/lrama/main.cr -- $(CRYSTAL_SAMPLE_DIR)/sql.y -o $(CRYSTAL_SAMPLE_DIR)/sql_parser.cr
	@CRYSTAL_CACHE_DIR=$(CRYSTAL_CACHE_DIR) crystal build --release $(CRYSTAL_SAMPLE_DIR)/sql_parser.cr -o $(TMP_DIR)/sql_parser
	@if [ ! -f $(TMP_DIR)/sql_c ]; then \
		ruby lrama/exe/lrama -d lrama/sample/sql.y -o $(TMP_DIR)/sql.c; \
		cc -Wall $(TMP_DIR)/sql.c -I . -o $(TMP_DIR)/sql_c; \
	fi
	@if [ ! -f samples/sql_input_big.sql ]; then \
		ruby -e 'src = File.read("samples/sql_input.sql"); File.write("samples/sql_input_big.sql", src * 200)'; \
	fi
	@hyperfine --warmup 5 --min-runs 30 \
	  "cat samples/sql_input_big.sql | $(TMP_DIR)/sql_parser >/dev/null" \
	  "cat samples/sql_input_big.sql | $(TMP_DIR)/sql_c >/dev/null" | tee $(BENCH_REPORT)

run_benchmark_sql_logos: $(TMP_DIR)
	@CRYSTAL_CACHE_DIR=$(CRYSTAL_CACHE_DIR) crystal run src/lrama/main.cr -- $(CRYSTAL_SAMPLE_DIR)/sql.y -o $(CRYSTAL_SAMPLE_DIR)/sql_parser.cr
	@CRYSTAL_CACHE_DIR=$(CRYSTAL_CACHE_DIR) crystal build --release $(CRYSTAL_SAMPLE_DIR)/sql_parser.cr -o $(TMP_DIR)/sql_parser
	@CRYSTAL_CACHE_DIR=$(CRYSTAL_CACHE_DIR) crystal build --release -Duse_logos_generated_lexer $(CRYSTAL_SAMPLE_DIR)/sql_parser.cr -o $(TMP_DIR)/sql_parser_logos
	@if [ ! -f samples/sql_input_big.sql ]; then \
		ruby -e 'src = File.read("samples/sql_input.sql"); File.write("samples/sql_input_big.sql", src * 200)'; \
	fi
	@hyperfine --warmup 5 --min-runs 30 \
	  "cat samples/sql_input_big.sql | $(TMP_DIR)/sql_parser >/dev/null" \
	  "cat samples/sql_input_big.sql | $(TMP_DIR)/sql_parser_logos >/dev/null" | tee $(LOGOS_BENCH_REPORT)

run_vcard_sample: $(TMP_DIR)
	@CRYSTAL_CACHE_DIR=$(CRYSTAL_CACHE_DIR) crystal run src/lrama/main.cr -- samples/vcard.y -o samples/vcard_parser.cr
	@CRYSTAL_CACHE_DIR=$(CRYSTAL_CACHE_DIR) crystal build --release samples/vcard_parser.cr -o $(TMP_DIR)/vcard_parser
	@cat samples/vcard_input.vcf | $(TMP_DIR)/vcard_parser

run_vcard_rfc_sample: $(TMP_DIR)
	@CRYSTAL_CACHE_DIR=$(CRYSTAL_CACHE_DIR) crystal run src/lrama/main.cr -- samples/vcard_rfc.y -o samples/vcard_rfc_parser.cr
	@CRYSTAL_CACHE_DIR=$(CRYSTAL_CACHE_DIR) crystal build --release samples/vcard_rfc_parser.cr -o $(TMP_DIR)/vcard_rfc_parser
	@cat samples/vcard_input.vcf | $(TMP_DIR)/vcard_rfc_parser

# Clean temporary files, logs, and build artifacts
clean:
	rm -rf temp/*
	rm -rf log/*
	rm -rf .crystal-cache
	rm -f *.dwarf
	rm -f samples/*_parser.cr
	rm -f $(EXAMPLE_BINARIES)
	@echo "Cleaned temp/, log/, .crystal-cache/, *.dwarf, and example binaries"

# Run benchmarks
benchmark:
	crystal run benchmarks/benchmark.cr --release

# Run a specific example
run-example:
	@if [ -z "$(EXAMPLE)" ]; then \
		echo "Usage: make run-example EXAMPLE=basic_example"; \
		echo "Available examples:"; \
		ls -1 examples/*.cr | xargs -n1 basename | sed 's/.cr$$//'; \
	else \
		crystal run examples/$(EXAMPLE).cr; \
	fi

# Help
help:
	@echo "lrama - Crystal parser generator"
	@echo ""
	@echo "Available targets:"
	@echo "  build              - Build the library"
	@echo "  build-examples     - Build all examples (output in examples/)"
	@echo "  install            - Install dependencies"
	@echo "  update             - Update dependencies"
	@echo "  update_lrama       - Update ruby lrama submodule"
	@echo "  update_racc        - Update ruby racc submodule"
	@echo "  update_submodules  - Update ruby lrama and racc submodules"
	@echo "  spec               - Run tests (excluding interactive)"
	@echo "  lint               - Check source/spec formatting and Ameba"
	@echo "  test               - Alias for spec"
	@echo "  spec-logos         - Test Logos grammar and generated lexers"
	@echo "  spec-alys          - Trace lrama allocations and verify converter output"
	@echo "  spec-precedence    - Compare required constructors with the Ruby oracle"
	@echo "  spec-identity      - Compare Symbol identity and nullable Type with Ruby"
	@echo "  spec-counter       - Compare arbitrary-size Counter sequences with Ruby"
	@echo "  spec-actions       - Compare RHS/action and full declaration probes with Ruby"
	@echo "  spec-lowering      - Compare raw rule identities, locations and diagnostics"
	@echo "  spec-declarations  - Compare ordered declaration nodes and evaluation with Ruby"
	@echo "  spec-terminals     - Compare terminal redeclarations and resolver effects with Ruby"
	@echo "  spec-characters    - Compare character codes and allocation with Ruby (both lexers)"
	@echo "  spec-normalization - Compare precedence normalization and check collection contracts"
	@echo "  spec-params        - Compare parameter order and execute generated APIs (both lexers)"
	@echo "  spec-strings       - Compare escaped aliases, tag paths and typed action references"
	@echo "  spec-quoting       - Compare action quote/comment scanning and execute native interpolation"
	@echo "  spec-rule-values   - Compare Rule equality, displays, traces and diagnostics"
	@echo "  spec-conflicts     - Compare LALR/IELR conflict selection, counts and expectations"
	@echo "  spec-analysis-reports - Compare reports, IELR, traces and CLI routing; execute parsers"
	@echo "  spec-runtime-execution - Execute semantic/runtime corpus across all backends"
	@echo "  spec-diagnostics   - Compare all warnings and CLI workflows; execute generated parsers"
	@echo "  spec-empty-warnings - Compare implicit-empty source diagnostics and dispatch"
	@echo "  spec-mixed-warnings - Compare mixed action reference warnings and dispatch"
	@echo "  spec-token-warnings - Compare token declaration warnings, spans and dispatch"
	@echo "  spec-table-actions - Compare generated reduction actions and execute parsers"
	@echo "  spec-read-follow   - Compare LALR propagation phases and ownership boundaries"
	@echo "  spec-kernel-follows - Compare IELR kernel membership and dependencies"
	@echo "  spec-items         - Compare Item values, progression, slices and displays"
	@echo "  spec-aggregation   - Compare LALR lookahead aggregation and LALR/IELR graphs"
	@echo "  spec-follow-bitmaps - Compare direct follow bitmap flow and IELR graphs"
	@echo "  spec-materialization - Compare lookahead materialization and reconstruction"
	@echo "  spec-origins       - Compare cached predecessor origins, dependencies and IELR graphs"
	@echo "  spec-annotations   - Compare distinct IELR annotation paths, caches and split graphs"
	@echo "  spec-transitions   - Compare state transition caches and includes/lookback relations"
	@echo "  spec-directives    - Compare complete directive names, boundaries and diagnostics"
	@echo "  spec-trivia        - Compare bounded grammar trivia/lookahead and generated parsers"
	@echo "  spec-bodies        - Compare protected action/prologue/EOF captures and generated programs"
	@echo "  inventory          - Audit SQLite, source pin and reference paths"
	@echo "  spec-counterexample-contracts - Compare missing paths, cached derivations and complete reports"
	@echo "  spec-sparse-rules   - Compare nullable rule metadata, identity, actions and prepared states"
	@echo "  spec-semantic-values - Execute object/struct/nullable values, hooks and typed repair"
	@echo "  spec-rule-code-projections - Compare rule C/code/diagram queries, states and execution"
	@echo "  spec-token-reference-metadata - Compare nullable reference flags, marking and execution"
	@echo "  spec-declaration-syntax - Compare strict declarations, EOF, states, CLI and execution"
	@echo "  spec-integer-tokens - Compare integer token storage, directives, states and execution"
	@echo "  spec-empty-tokens  - Compare locationless Empty tokens, nullable lowering and execution"
	@echo "  spec-synthetic-tags - Compare locationless tags, lowering, states and execution"
	@echo "  spec-type-registry - Compare type registry edits, tagged lowering, states and execution"
	@echo "  spec-rule-builders - Compare builder registry edits, lowering, states and execution"
	@echo "  spec-normalized-rules - Compare rule/index identity, lifecycle, states and execution"
	@echo "  spec-feature-flags - Compare bare flags, directives, CLI and location execution"
	@echo "  spec-parameterized-registry - Compare registry lifecycle, lowering and execution"
	@echo "  spec-parameterized-contracts - Compare rule constructors, lowering and execution"
	@echo "  spec-auxiliary-code - Compare aux projections and execute updated output snippets"
	@echo "  spec-declaration-code - Compare declaration records and execute repair consumers"
	@echo "  spec-lexer-tokens - Compare token display, metadata, validation and consumers"
	@echo "  spec-grammar-projections - Compare root hooks, code wrappers and setter contracts"
	@echo "  spec-source-locations - Compare source files, partial spans and exact caret diagnostics"
	@echo "  spec-linked-diagrams - Compare linked SVG semantics and execute diagram CLI output"
	@echo "  spec-command-semantic-names - Execute declared type/name collision consumers"
	@echo "  spec-command-class-names - Execute reserved parser names with typed consumers"
	@echo "  spec-command-io - Compare Command IO ownership and execute numeric output names"
	@echo "  spec-cli-lifecycle - Compare CLI options, input lifecycle, boundaries and execution"
	@echo "  spec-cli-report - Compare command/logger/reporter/tracer contracts and boundaries"
	@echo "  spec-crg           - Generate and execute .crg grammar parsers across lexer backends"
	@echo "  spec-product-smoke - Check primitive, stateful and rejected backend/configuration cells"
	@echo "  spec-parse-result - Execute typed parse-result API consumers across both lexer backends"
	@echo "  spec-product-matrix - Run the full supported interaction and boundary matrix"
	@echo "  spec-error-reduction - Run generated LAC/error-reduction interaction contracts"
	@echo "  spec-error-witnesses[-runtime] - Replay native/generated error witnesses"
	@echo "  spec-native-code-literals[-runtime] - Protect and execute native literal contracts"
	@echo "  spec-correctness-open - Run maintained C2-C5 correctness contracts"
	@echo "  spec-correctness-c2[-full] - Alias for fast/full LAC and error-reduction contracts"
	@echo "  spec-correctness-c3/c4/c5 - Run the named correctness contract"
	@echo "  porting-adoption - Exercise receipts, fresh clones and rejection checks"
	@echo "  inventory-legacy - Validate frozen regex migration inputs"
	@echo "  porting-readiness - Replay full-scope discovery and strict migration provenance"
	@echo "  inventory-preflight - Verify pinned Porting binary, grammars and backends"
	@echo "  format             - Format src/ and spec/"
	@echo "  docs               - Generate documentation"
	@echo "  clean              - Clean temp/, log/, cache, and built examples"
	@echo "  benchmark          - Run performance benchmarks"
	@echo "  run-example        - Run an example (EXAMPLE=name)"
	@echo "  samples-crystal    - Generate/build/run Crystal sample parsers"
	@echo "  samples-ruby       - Generate/build/run Ruby C sample parsers"
	@echo "  samples-all        - Run Crystal and Ruby sample suites"
	@echo "  run_benchmark      - Build samples and run hyperfine; write $(BENCH_REPORT)"
	@echo "  run_benchmark_sql_logos - Compare SQL parser runtime (default vs logos-generated); write $(LOGOS_BENCH_REPORT)"
	@echo "  run_vcard_sample   - Generate/build/run the vCard parser sample"
	@echo "  run_vcard_rfc_sample - Generate/build/run the RFC-style vCard parser sample"
	@echo "  help               - Show this help"

.PHONY: spec-token-profile-correctness spec-error-reduction
spec-token-profile-correctness:
	bash spec/integration/token_profile_correctness.sh
spec-error-reduction:
	python3 scripts/audit/error_reduction_correctness.py --full

# Maintained C2-C5 correctness contracts.
.PHONY: spec-correctness-open spec-correctness-c2 spec-correctness-c2-full spec-correctness-c3 spec-correctness-c4 spec-correctness-c5
spec-correctness-open:
	python3 scripts/audit/deferred_correctness.py all
spec-correctness-c2:
	python3 scripts/audit/error_reduction_correctness.py
spec-correctness-c2-full:
	python3 scripts/audit/error_reduction_correctness.py --full
spec-correctness-c3: spec-error-witnesses

.PHONY: spec-error-witnesses spec-error-witnesses-runtime
spec-error-witnesses:
	crystal spec spec/error_witnesses_spec.cr
spec-error-witnesses-runtime:
	python3 scripts/audit/error_witnesses.py
spec-correctness-c4: spec-native-code-literals

.PHONY: spec-native-code-literals spec-native-code-literals-runtime
spec-native-code-literals:
	crystal spec spec/native_code_literals_spec.cr
spec-native-code-literals-runtime:
	python3 scripts/audit/native_code_literals.py
spec-correctness-c5:
	crystal spec spec/pslr_nullable_patterns_spec.cr spec/pslr_byte_regex_spec.cr spec/pslr_conformance_spec.cr spec/pslr_successor_paths_spec.cr

.PHONY: spec-pslr-runtime spec-pslr-conformance
spec-pslr-runtime:
	python3 scripts/audit/pslr_conformance/regressions.py
spec-pslr-conformance:
	python3 scripts/audit/pslr_conformance/run.py
