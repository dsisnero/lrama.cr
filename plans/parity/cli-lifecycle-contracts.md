# CLI define values and input lifecycle (queued)

Source evidence: `lrama/lib/lrama/option_parser.rb` handles -D with
`key, value = v.split('=', 2)`, retaining nil for a bare key and commas inside a
value. Native OptionParser#parse_define uses parse_csv and replaces absence with
an empty string, while Options#define restricts values to String. Grammar#define
and GrammarParser already support nullable values.

First Red: parse -Dfeature and assert a present key with nil value, distinct from
-Dfeature=. Then preserve comma/equals-containing values, repeated option ordering,
empty-name/source error behavior and the actual mutated argv/options data.
Do not silently retain a convenience split as source-compatible behavior.

Integration scope: source Options/OptionParser constructor/default and parser-reuse
identity, feature define propagation into parsed grammar and actual CLI outcomes,
file versus named-STDIN handling and input ownership, derived report/header paths,
error/diagnostic output and generation/warning/report ordering. Compare complete
shared option data and source/native exception/exit boundaries. C versus Crystal
skeleton/output/header choices and native profiling/CST extensions remain explicit;
source Command workflow maps to native CLI.run rather than a fabricated class match.

Exit: source-derived Red/Green and complete option/lifecycle/CLI payloads, both
frontends/generated lexer modes with parser execution, relevant existing warning/
report/feature-flag checks, lint/test/inventory, reviewed scoped ledger evidence,
concrete full-acceptance/remaining API audit steps, then commit/rebase/push/clean sync.
