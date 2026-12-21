# Shared declaration syntax-error contracts (queued)

Source Parser rejects unexpected declaration tokens and reports full token/EOF
locations through on_error. Native still retains arbitrary unhandled tokens and
uses custom Expected messages at several required-argument helpers. Integer-token
work covers misplaced integers and %expect arguments; preserve that evidence.

First Red: a bare declaration identifier before %% must raise the exact source
parse error instead of becoming an ignored NativeToken. Add source-derived cases
for missing/wrong %require/%define arguments and EOF, then token/type/precedence,
parameterized declarations and nested parameter blocks. Inspect parser.y/generated
parser and native intake helpers before changing shared versus native-only syntax.

Complete strict shared declaration intake while preserving explicit native %lexer
and Crystal code extensions. Compare complete errors and partial declaration state,
source token sites and protected code/trivia. Validate accepted declarations through
lowering, LALR/IELR, CLI and generated execution in both frontend/generated lexer
modes. Run affected gates, update scoped evidence and actionable next work, commit,
rebase, push and verify clean synchronization before the next capability phase.
