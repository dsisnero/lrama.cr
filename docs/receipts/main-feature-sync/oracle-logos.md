# PSLR(1) conformance: ruby /Volumes/extreme_ssd/repos/github.com/dsisnero/lrama.cr/temp/feature-main-sync/scripts/audit/pslr_conformance/adapter.rb

All requirements hold.

- Fixed grammars: 68
- Random grammars: 20 (from 1000)
- Grammars with random patterns: 10 (from 1000)
- Time: 315s

## Requirements

| Requirement | Result | Text | Grammars |
| --- | --- | --- | --- |
| LEX-01 | pass | A token matches only if its pattern covers the whole of a text which starts at the beginning of the remaining input. | lex-bytes, lex-dialect |
| LEX-02 | pass | A pattern which can match the empty string is refused. | lex-nullable-alternative, lex-nullable-optional, lex-nullable |
| LEX-03 | pass | All tokens which match the same text take part in the conflict resolution. None is dropped. | prec-identity |
| LEX-04 | pass | The input is read as bytes. NUL, newline and bytes from 0x80 follow the same rules as all others. | lex-bytes |
| LEX-05 | pass | A token which is used in a rule but has no pattern is refused. | lex-no-pattern |
| PREC-01 | pass | `A <- B`: B wins when both match the same text. | prec-identity |
| PREC-02 | pass | `A -~ B`: the longer match wins. Swapping the sides changes nothing. | lex-dialect, prec-longest |
| PREC-03 | pass | `A <~ B` means the same as both `<-` and `-~`. | prec-tilde |
| PREC-04 | pass | `A -< B`: B wins when the lengths differ, whichever is longer. | prec-token-length |
| PREC-05 | pass | `A << B` means the same as both `<-` and `-<`. | prec-token-both |
| PREC-06 | pass | `A -s B`: the shorter match wins. Swapping the sides changes nothing. | prec-shortest |
| PREC-07 | pass | `A <s B` means the same as both `<-` and `-s`. | prec-shortest-both, res-many-losers |
| PREC-08 | pass | Among matches of one token with different lengths, the longest wins by default and the shortest wins with `A -s A`. | prec-shortest, prec-tilde |
| PREC-09 | pass | `A <- B` and `B <- C` do not relate A and C. | prec-intransitive |
| PREC-10 | pass | A conflict which no declaration decides is never resolved silently by declaration order or by the longest match. | prec-unresolved-identity, prec-unresolved-length |
| PREC-11 | pass | A match is selected only if it is the only one which wins against all others. A cycle or a contradiction leaves the conflict unresolved. | prec-contradiction, prec-cycle-identity, prec-cycle-length, prec-intransitive, prec-mixed-length, prec-mutual |
| PREC-12 | pass | A set of `%symbol-set` and `yyall` stand for all pairs of their tokens. | prec-sets |
| PREC-13 | pass | A declaration which prefers a token to itself for the same text, like `A <~ A`, is refused. | prec-self-identity |
| RES-01 | pass | A longer match is selected only if it wins against all tokens with a shorter match, not only against the best one so far. | prec-cycle-length, prec-mixed-length, res-all-shorter, res-loops, res-path-dependent |
| RES-02 | pass | A shorter match which wins against all tokens with a longer match is selected with its own length. | prec-token-both, prec-token-length, res-all-losers, res-many-losers |
| RES-03 | pass | Beyond an unresolved conflict, the resolution goes on without a best match so far. | res-after-conflict |
| RES-04 | pass | Every unresolved conflict in a state which the parser can reach is reported and makes the generation fail. A conflict in a state which became unreachable because precedence removed a shift does not. | prec-unresolved-identity, prec-unresolved-length, res-after-conflict, res-same-profile, res-unreachable |
| RES-05 | pass | The resolution ends for patterns with repetition, too. Different paths to one scanner state are looked at separately, a profile is reported once for each parser state, and nothing is reported where no token matches at the end of the input. | res-loops-unresolved, res-loops, res-no-match, res-path-dependent, res-same-profile |
| RES-06 | pass | A `%lex-prec` which decides no conflict is reported, and one which decides a conflict is not. | res-useless |
| RES-07 | pass | A reported conflict happens in some context. If all merged contexts are unresolved, their tokens may be reported together as one conflict. | res-merged-report, res-split-report |
| SCAN-01 | pass | If a token which the parser state accepts matches, only such tokens are candidates. | err-row-first, lay-string, lr-template, scan-state |
| SCAN-02 | pass | The selected token and length are those of the best match among all candidates of the state. | prec-longest, prec-shortest, prec-tilde, prec-token-length, scan-state |
| SCAN-03 | pass | At the end of the input, the token for the end of the input is returned. | scan-state |
| SCAN-04 | pass | The input advances by the length of the selected match, however far the scanner has read. | prec-longest, prec-shortest, prec-token-length |
| SCAN-05 | pass | The scanner uses the parser state at the time when a token is requested. A state whose only action is one reduction reduces without reading a token. | lr-nullable, scan-after-reduction, scan-state |
| ACC-01 | pass | acc(sp) consists of the tokens which state sp can shift and the lookahead tokens of its reductions. | acc-reduction |
| ACC-02 | pass | acc(sp) is taken from the actions after parser conflicts have been resolved. Tokens which `%nonassoc` turns into errors are not in it. | lr-nonassoc, scan-after-reduction |
| ACC-03 | pass | Lookahead tokens which a default reduction removes from the tables stay in acc(sp). | acc-reduction |
| TIE-01 | pass | The relation of `%lex-tie` is reflexive, symmetric and transitive. | tie-closure, tie-token-set |
| TIE-02 | pass | The scanner uses acc(sp) together with all tokens tied to it. If an added token is selected and the parser can not accept it, that is a syntax error. | tie-closure, tie-specificity |
| TIE-03 | pass | A `%lex-tie` with a set ties only pairs which really conflict. One between two tokens ties them without a conflict, too. | tie-sets, tie-token-set |
| TIE-04 | pass | Pairs of tokens which can conflict and of which some parser state accepts only one are reported as tie candidates. | tie-candidates, tie-no-tie |
| TIE-05 | pass | `%lex-no-tie` only stops the report of a candidate. It is symmetric but not transitive. Among several declarations for a pair, the most specific one counts. | tie-no-tie-pairs, tie-no-tie, tie-specificity |
| TIE-06 | pass | A `%lex-no-tie` for a pair which is tied by transitivity is refused. | tie-contradiction |
| LR-01 | pass | For valid inputs, shifts and reductions happen in the same order as with canonical LR(1). | lr-conflicts, lr-lane, lr-precedence, lr-reduce-reduce |
| LR-02 | pass | A token which is an error in canonical LR(1) is not shifted. | lr-nonassoc, scan-after-reduction |
| LR-03 | pass | Two states are merged only if for every input at least one of them has no match, both select the same best match, or both are unresolved. | lr-chain, lr-same-winner, lr-template, res-split-report |
| LR-04 | pass | The condition for merging also holds in the states which shifts and gotos lead to. | lr-after-shifts, lr-chain, lr-nullable, lr-recursion |
| LR-05 | pass | States are not split only because one of them has no match for an input or because of tokens which do not conflict. | err-lac, lr-disjoint, lr-mergeable, lr-same-winner |
| LR-06 | pass | The number of states is at least that of LALR(1) and at most that of canonical LR(1). | lr-disjoint, lr-mergeable, lr-template |
| LR-07 | pass | The condition for merging uses acc with tied tokens and layout tokens. | tie-split |
| LR-08 | pass | Merging can be switched off, which gives as many states as canonical LR(1). The lookahead is still checked then. | lr-nonassoc, lr-recursion, lr-template |
| ERR-01 | pass | If a token of the parser state matches, a longer match of another token does not change the selection. | err-row-first |
| ERR-02 | pass | If no token of the parser state matches, the token is selected from the matches of all tokens. Pairs with a `%lex-prec` follow it. | err-fallback |
| ERR-03 | pass | In a selection from all tokens, pairs without a `%lex-prec` are decided by the longest match and then by declaration order. | err-fallback |
| ERR-04 | pass | If no token matches at all, one character (one byte) is read as an erroneous token. | err-fallback |
| ERR-05 | pass | No reduction (rule action) happens on a lookahead which will be a syntax error. | err-lac, lr-nonassoc, scan-after-reduction |
| ERR-06 | pass | The expected tokens of an error report are those which canonical LR(1) accepts at that point. | err-lac, lr-nonassoc |
| ERR-07 | pass | The exploratory parse which checks a lookahead runs no rule action. | err-lac |
| LAY-01 | pass | Tokens whose name starts with `YYLAYOUT` are recognized in every state which reads a token. | lay-comments, lay-string, scan-state |
| LAY-02 | pass | Layout tokens are not given to the parser, and scanning goes on in the same state. | lay-comments, lr-template |
| LAY-03 | pass | Layout tokens take part in precedence declarations and conflict reports like all other tokens. | lay-comments, lay-string, lay-unresolved |
| LAY-04 | pass | The texts of consecutive layout tokens are joined and given to the action of the next token only. | lay-comments |
| LAY-05 | pass | Layout at the end of the input is given to the action of the token for the end of the input. | lay-comments |
| ACT-01 | pass | A `%token-action` runs once for each token which the parser gets, in the order of reading. | act-values, lay-comments, prec-token-length |
| ACT-02 | pass | The value made by a `%token-action` reaches the rule actions as the value of that token. | act-values |
