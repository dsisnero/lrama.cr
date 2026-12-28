# Declared semantic-type / generated-name collisions

Integration status: the three reviewed Command repairs passed
[clean acceptance](../receipts/command-stack-integration/README.md); publication
to main awaits explicit approval after automatic review blocked the default push.
Earlier branch/unmerged and next-handoff notes below describe their original
checkpoints; current ordering is canonical in ../parity.md.

Active on isolated `fix/command-semantic-names`, stacked on published `ad5e9cb`.
The user selected the queued AstNode probe; review branches remain unmerged.

## Next / Red contract

Actual ast_node.cr generation returns success; consumer compilation fails with a
superclass mismatch between the prologue AstNode and the derived parser AstNode.
Pinned source Command permits output filenames without Crystal class semantics.
Native supports single-constant semantic type tags and already carries those names
in prepared grammar symbols. Use that metadata, not prologue text parsing.

First add focused public Command tests. Preserve base naming; repeatedly prefix
Parser until parser and emitted companion names avoid declared semantic types.
Reserve SemanticTypes for custom typed output; reserve Lexer/LogosToken only when
lexer rules exist, with both backend names reserved independently of frontend.
The exact tag names are a finite forbidden set, so repeated prefixes terminate.
No arbitrary prologue/import/macro name detection or source rewriting is claimed.

## Shared acceptance

Run actual typed AST consumers for parser, Lexer, SemanticTypes, LogosToken,
repeated/mixed prefixes, numeric/empty/core fallback and ordinary/external-lexer
controls across both grammar frontends and generated lexers. Keep the 126-runtime
name matrix, IO preservation, normal/CLI gates and real SQLite inventory. Refresh
only scoped partial evidence through Porting. Record exact boundaries and next
handoff, review the diff, commit/pull-rebase/push and verify clean sync.
No class-name override option, convenience API, residual sweep or resolver audit.

## Model and boundaries

Only prepared symbol tag members are considered, matching the native renderer's
single-constant semantic type domain. Opaque prologue text, require effects,
macros, declarations not named as semantic types, qualified/generic type syntax and
other metadata domains are not analyzed. The generated parser's base name retains
all prior runtime/digit/empty rules. Test that name and SemanticTypes, plus Lexer
and LogosToken when rules exist, against tag members; prefix and retry on overlap.
The first free candidate in this prefix sequence wins independently of tag order,
grammar frontend and generated-lexer flag. This is not a global shortest-name claim.
Finite tags and strictly growing candidates make the prefix search terminate.

Actual initial compile failed with superclass mismatch for AstNode. The added
public Command suite ran 27 examples with nine contract failures and no errors;
its two new controls and existing sixteen examples passed. Green passes all 27.
The integration executes 44 typed parses (eleven cases, four mode combinations),
retaining full AST output and Int32 channels. Four negative compiles retain the
undeclared Ast prologue boundary. A source ast_node.c control compiles/executes;
source filename observations do not imply equivalence of C/Crystal type APIs.

## Concrete next step

After acceptance and synchronization, review/integrate the three stacked main-based
Command IO, runtime-name and semantic-name repairs. First inspect the scoped diff
from main and replay the documented gates in a clean checkout before integration;
preserve the feature checkout, shared ledger and stash. This naming queue ends at
that handoff. Opaque consumer code remains explicit responsibility rather than a
queued parsing/override/convenience feature; residual/resolver work stays deferred.

## Exit evidence — complete reviewable handoff

All gates pass: lint 223 files; default/Logos 1,644 specs each; 44 typed semantic
consumers, four explicit negative compiles, prior 528-parse name matrix, IO/lifecycle/
report, 17 unchanged source Command specs, preflight and isolated inventory. Known
provider warnings remain 17. Fresh Porting verifies all 33 direct observations,
zero skips, eligibility true. Run/render partial rows gain scoped evidence at
revisions 5 through 7, counts unchanged. [Receipts](../receipts/command-semantic-names/README.md)
retain full limitations and exact outputs. The naming implementation queue is closed;
next is scoped stack review/integration, not another prologue-handling feature.
