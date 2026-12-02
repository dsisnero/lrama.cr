# Character codes and symbol-number allocation — active next area

Baseline: ruby/lrama `6e5d75d9679195e0973e87b7d0736da0dfb6549c`.
Terminal redeclarations are complete at the boundary in terminal-resolution.md.
Resume with the AGENTS.md gates, then start this separate atomic feature.

## First feature

Read current Symbols::Resolver#fill_terms_number/#fill_nterms_number/#used_numbers,
Lexer::Token::Char validation, parser character/code specs, and their Crystal
counterparts. Preserve terminal declaration merging and separate source sites.

1. Build a paired characterization corpus before implementation. Cover ASCII
   literals and equivalent escaped spellings (named, octal, hex, Unicode), code
   limits 0/1/255/256, explicit overrides, invalid/out-of-range encodings and
   named-token collisions with character codes. Distinguish parse-time literal
   validation from prepare-time allocation failures.
2. Compare symbol numbers and token codes after prepare: explicit codes above
   256, automatic codes above the largest explicit code, error's code 256 when
   available/occupied, multiple characters sharing a code, reserved/preassigned
   symbol numbers and nonterminal allocation. Include repeated calls and failure
   state where source behavior depends on them. Keep EOF object identity and
   alias metadata from the completed terminal-resolution feature.
3. Port failing upstream specs first and fix the single native resolver. Verify
   cache invalidation and used-number tracking against source, rather than
   extending existing native assumptions. Decide and document native numeric
   bounds; avoid silently wrapping codes or broad class-level parity claims.
4. Run native lint/test/inventory/build, all scoped oracle targets, Logos and
   Alys plus relevant upstream specs; update rows and plan, commit and sync.

## Following features

Precedence ordering/freezing; remaining parser diagnostics and typed constructor
coverage; plural-param generated APIs. Then state/IELR and output work in the
upgrade plan's order. Do not update references/dependencies just to resume.
