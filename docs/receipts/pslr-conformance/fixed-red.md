# PSLR(1) conformance: /Volumes/extreme_ssd/repos/github.com/dsisnero/lrama.cr/scripts/audit/pslr_conformance/adapter.rb

61 requirements: pass 37, fail 22, unknown 2.

- Fixed grammars: 68
- Random grammars: 0 (from 0)
- Grammars with random patterns: 0 (from 0)
- Time: 96s

## Requirements

| Requirement | Result | Text | Grammars |
| --- | --- | --- | --- |
| LEX-01 | fail | A token matches only if its pattern covers the whole of a text which starts at the beginning of the remaining input.<br>state 0 (after the start) with input "#\n": wrong length of REST | lex-bytes, lex-dialect |
| LEX-02 | pass | A pattern which can match the empty string is refused. | lex-nullable-alternative, lex-nullable-optional, lex-nullable |
| LEX-03 | pass | All tokens which match the same text take part in the conflict resolution. None is dropped. | prec-identity |
| LEX-04 | fail | The input is read as bytes. NUL, newline and bytes from 0x80 follow the same rules as all others.<br>state 0 (after the start) with input "#\n": wrong length of REST | lex-bytes |
| LEX-05 | fail | A token which is used in a rule but has no pattern is refused.<br>accepted a grammar which must be refused (a declaration or a pattern is invalid) | lex-no-pattern |
| PREC-01 | pass | `A <- B`: B wins when both match the same text. | prec-identity |
| PREC-02 | fail | `A -~ B`: the longer match wins. Swapping the sides changes nothing.<br>state 0 (after the start) with input "@\n": selected ANY although it does not match | lex-dialect, prec-longest |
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
| RES-04 | fail | Every unresolved conflict in a state which the parser can reach is reported and makes the generation fail. A conflict in a state which became unreachable because precedence removed a shift does not.<br>refused a grammar which must be accepted: Unresolved PSLR lexical conflicts | prec-unresolved-identity, prec-unresolved-length, res-after-conflict, res-same-profile, res-unreachable |
| RES-05 | pass | The resolution ends for patterns with repetition, too. Different paths to one scanner state are looked at separately, a profile is reported once for each parser state, and nothing is reported where no token matches at the end of the input. | res-loops-unresolved, res-loops, res-no-match, res-path-dependent, res-same-profile |
| RES-06 | unknown | A `%lex-prec` which decides no conflict is reported, and one which decides a conflict is not.<br>useless: the adapter returns no list of useless rules | res-useless |
| RES-07 | pass | A reported conflict happens in some context. If all merged contexts are unresolved, their tokens may be reported together as one conflict. | res-merged-report, res-split-report |
| SCAN-01 | pass | If a token which the parser state accepts matches, only such tokens are candidates. | err-row-first, lay-string, lr-template, scan-state |
| SCAN-02 | pass | The selected token and length are those of the best match among all candidates of the state. | prec-longest, prec-shortest, prec-tilde, prec-token-length, scan-state |
| SCAN-03 | pass | At the end of the input, the token for the end of the input is returned. | scan-state |
| SCAN-04 | pass | The input advances by the length of the selected match, however far the scanner has read. | prec-longest, prec-shortest, prec-token-length |
| SCAN-05 | pass | The scanner uses the parser state at the time when a token is requested. A state whose only action is one reduction reduces without reading a token. | lr-nullable, scan-after-reduction, scan-state |
| ACC-01 | pass | acc(sp) consists of the tokens which state sp can shift and the lookahead tokens of its reductions. | acc-reduction |
| ACC-02 | fail | acc(sp) is taken from the actions after parser conflicts have been resolved. Tokens which `%nonassoc` turns into errors are not in it.<br>"n+n=n+n": expected N(n) r4 PLUS(+) N(n) r4 EQ(=) r3 N(n) r4 PLUS(+) N(n) r4 $end() r3 r2 r1 ok, got N(n) r4 PLUS(+) N(n) r4 r3 EQ(=) N(n) r4 PLUS(+) N(n) r4 r3 $end() r2 r1 ok | lr-nonassoc, scan-after-reduction |
| ACC-03 | pass | Lookahead tokens which a default reduction removes from the tables stay in acc(sp). | acc-reduction |
| TIE-01 | fail | The relation of `%lex-tie` is reflexive, symmetric and transitive.<br>state 1 (after X) with input "m": expected M, got W | tie-closure, tie-token-set |
| TIE-02 | fail | The scanner uses acc(sp) together with all tokens tied to it. If an added token is selected and the parser can not accept it, that is a syntax error.<br>state 4 (after T) with input "d": expected D1, got D2 | tie-closure, tie-specificity |
| TIE-03 | fail | A `%lex-tie` with a set ties only pairs which really conflict. One between two tokens ties them without a conflict, too.<br>state 1 (after X) with input "a": expected A, got Z | tie-sets, tie-token-set |
| TIE-04 | fail | Pairs of tokens which can conflict and of which some parser state accepts only one are reported as tie candidates.<br>does not report the candidate IF and ID | tie-candidates, tie-no-tie |
| TIE-05 | fail | `%lex-no-tie` only stops the report of a candidate. It is symmetric but not transitive. Among several declarations for a pair, the most specific one counts.<br>state 4 (after T) with input "d": expected D1, got D2 | tie-no-tie-pairs, tie-no-tie, tie-specificity |
| TIE-06 | fail | A `%lex-no-tie` for a pair which is tied by transitivity is refused.<br>accepted a grammar which must be refused (a declaration or a pattern is invalid) | tie-contradiction |
| LR-01 | fail | For valid inputs, shifts and reductions happen in the same order as with canonical LR(1).<br>timing: state 4 (after A A): expected reads_token, got reduces_first | lr-conflicts, lr-lane, lr-precedence, lr-reduce-reduce |
| LR-02 | fail | A token which is an error in canonical LR(1) is not shifted.<br>timing: state 8 (after N PLUS N): expected reads_token, got reduces_first | lr-nonassoc, scan-after-reduction |
| LR-03 | pass | Two states are merged only if for every input at least one of them has no match, both select the same best match, or both are unresolved. | lr-chain, lr-same-winner, lr-template, res-split-report |
| LR-04 | pass | The condition for merging also holds in the states which shifts and gotos lead to. | lr-after-shifts, lr-chain, lr-nullable, lr-recursion |
| LR-05 | pass | States are not split only because one of them has no match for an input or because of tokens which do not conflict. | err-lac, lr-disjoint, lr-mergeable, lr-same-winner |
| LR-06 | pass | The number of states is at least that of LALR(1) and at most that of canonical LR(1). | lr-disjoint, lr-mergeable, lr-template |
| LR-07 | fail | The condition for merging uses acc with tied tokens and layout tokens.<br>state 5 (after Q X) with input "b": expected B, got C | tie-split |
| LR-08 | unknown | Merging can be switched off, which gives as many states as canonical LR(1). The lookahead is still checked then.<br>canonical: merging can not be switched off | lr-nonassoc, lr-recursion, lr-template |
| ERR-01 | pass | If a token of the parser state matches, a longer match of another token does not change the selection. | err-row-first |
| ERR-02 | pass | If no token of the parser state matches, the token is selected from the matches of all tokens. Pairs with a `%lex-prec` follow it. | err-fallback |
| ERR-03 | pass | In a selection from all tokens, pairs without a `%lex-prec` are decided by the longest match and then by declaration order. | err-fallback |
| ERR-04 | pass | If no token matches at all, one character (one byte) is read as an erroneous token. | err-fallback |
| ERR-05 | fail | No reduction (rule action) happens on a lookahead which will be a syntax error.<br>"n+nn": expected N(n) r4 PLUS(+) N(n) r4 N(n) error@3, got N(n) r4 PLUS(+) N(n) r4 r3 N(n) error@3 | err-lac, lr-nonassoc, scan-after-reduction |
| ERR-06 | pass | The expected tokens of an error report are those which canonical LR(1) accepts at that point. | err-lac, lr-nonassoc |
| ERR-07 | pass | The exploratory parse which checks a lookahead runs no rule action. | err-lac |
| LAY-01 | fail | Tokens whose name starts with `YYLAYOUT` are recognized in every state which reads a token.<br>state 0 (after the start) with input "//\n": wrong length of YYLAYOUT_LINE | lay-comments, lay-string, scan-state |
| LAY-02 | fail | Layout tokens are not given to the parser, and scanning goes on in the same state.<br>"a//x\n/b": expected ID(a) r2 _ _ DIV(/) ID(b) r1 $end() ok, got ID(a) r2 _ $end() ok | lay-comments, lr-template |
| LAY-03 | fail | Layout tokens take part in precedence declarations and conflict reports like all other tokens.<br>state 0 (after the start) with input "//\n": wrong length of YYLAYOUT_LINE | lay-comments, lay-string, lay-unresolved |
| LAY-04 | fail | The texts of consecutive layout tokens are joined and given to the action of the next token only.<br>"//\n": expected YYLAYOUT_LINE(//) YYLAYOUT_SPACE(\n) $end after "//\n", got YYLAYOUT_LINE(//\n) $end after "//\n" | lay-comments |
| LAY-05 | fail | Layout at the end of the input is given to the action of the token for the end of the input.<br>"//\n": expected YYLAYOUT_LINE(//) YYLAYOUT_SPACE(\n) $end after "//\n", got YYLAYOUT_LINE(//\n) $end after "//\n" | lay-comments |
| ACT-01 | fail | A `%token-action` runs once for each token which the parser gets, in the order of reading.<br>"a//x\n/b": expected ID(a) r2 _ _ DIV(/) ID(b) r1 $end() ok, got ID(a) r2 _ $end() ok | act-values, lay-comments, prec-token-length |
| ACT-02 | pass | The value made by a `%token-action` reaches the rule actions as the value of that token. | act-values |

## Differences

### lay-comments

- scan: state 0 (after the start) with input "//\n": wrong length of YYLAYOUT_LINE
- scan: state 2 (after ID) with input "//\n": wrong length of YYLAYOUT_LINE
- scan: state 4 (after ID DIV) with input "//\n": wrong length of YYLAYOUT_LINE
- run: "a//x\n/b": expected ID(a) r2 _ _ DIV(/) ID(b) r1 $end() ok, got ID(a) r2 _ $end() ok
- layout: "//\n": expected YYLAYOUT_LINE(//) YYLAYOUT_SPACE(\n) $end after "//\n", got YYLAYOUT_LINE(//\n) $end after "//\n"
- layout: "//!\n": expected YYLAYOUT_LINE(//!) YYLAYOUT_SPACE(\n) $end after "//!\n", got YYLAYOUT_LINE(//!\n) $end after "//!\n"

```yacc
//! purpose: White space and two kinds of comments are skipped, and their text is given to the action of the next token
//! requirements: LAY-01 LAY-02 LAY-03 LAY-04 LAY-05 ACT-01
//! verdict: accept
//! golden: "a / b" => ID DIV ID | ok
//! golden: "a//x\n/b" => ID DIV ID | ok
//! golden: "/*/*/a /**/ /b*/" => ID DIV ID $undefined | error@14
//! golden: " " => $end | error@1
%token-pattern ID /[a-z]+/
%token-pattern DIV /\//
%token-pattern YYLAYOUT_SPACE /[ \n]+/
%token-pattern YYLAYOUT_LINE /\/\/.*/
%token-pattern YYLAYOUT_BLOCK /\/\*(.|\n)*\*\//
%lex-prec DIV -~ YYLAYOUT_LINE
%lex-prec DIV -~ YYLAYOUT_BLOCK
%lex-prec YYLAYOUT_BLOCK -s YYLAYOUT_BLOCK
%%
e: e DIV ID | ID;
```

### lay-string

- ties: does not report the candidate TEXT and CLOSE
- error: "a a": expected ID(a) r1 _ ID(a) error@2, got ID(a) r1 TEXT( a) error@1
- error: "aa aa": expected ID(aa) r1 _ ID(aa) error@3, got ID(aa) r1 TEXT( aa) error@2
- error: "a \"": expected ID(a) r1 _ Q(\") error@2, got ID(a) r1 TEXT( ) error@1

```yacc
//! purpose: In a string, its content is preferred to white space, and expressions can be embedded (composition of different languages)
//! requirements: LAY-03 SCAN-01 LAY-01
//! verdict: accept
//! golden: "\"a b\"" => Q TEXT Q | ok
//! golden: "\" #{ a } \"" => Q TEXT OPEN ID CLOSE TEXT Q | ok
//! golden: "\"#{ \"x\" }\"" => Q OPEN Q TEXT Q CLOSE Q | ok
%token-pattern ID /[a-z]+/
%token-pattern Q /"/
%token-pattern TEXT /[^"#]+/
%token-pattern OPEN /#\{/
%token-pattern CLOSE /\}/
%token-pattern YYLAYOUT / +/
%lex-prec YYLAYOUT << TEXT
%%
e: ID | Q parts Q;
parts: %empty | parts part;
part: TEXT | OPEN e CLOSE;
```

### lex-bytes

- scan: state 0 (after the start) with input "#\n": wrong length of REST
- scan: state 5 (after WORD) with input "#\n": wrong length of REST
- run: "#x\ny": expected REST(#x) r4 r1 NL(\n) r5 r2 WORD(y) r3 r2 $end() ok, got REST(#x\ny) r4 r1 $end() ok
- run: "#\n": expected REST(#) r4 r1 NL(\n) r5 r2 $end() ok, got REST(#\n) r4 r1 $end() ok
- run: "\u0000#\n": expected OTHER(\x00) r6 r1 REST(#) r4 r2 NL(\n) r5 r2 $end() ok, got OTHER(\x00) r6 r1 REST(#\n) r4 r2 $end() ok
- error: "#\n!": expected REST(#) r4 r1 NL(\n) r5 r2 $undefined(!) error@2, got REST(#\n!) r4 r1 $end() ok
- error: "\u0000#\n!": expected OTHER(\x00) r6 r1 REST(#) r4 r2 NL(\n) r5 r2 $undefined(!) error@3, got OTHER(\x00) r6 r1 REST(#\n!) r4 r2 $end() ok
- error: "\n#\n!": expected NL(\n) r5 r1 REST(#) r4 r2 NL(\n) r5 r2 $undefined(!) error@3, got NL(\n) r5 r1 REST(#\n!) r4 r2 $end() ok

```yacc
//! purpose: NUL, newline and bytes from 0x80 are distinct characters
//! requirements: LEX-04 LEX-01
//! verdict: accept
//! golden: "a\u0000b" => WORD OTHER WORD | ok
//! golden: "#x\ny" => REST NL WORD | ok
%token-pattern WORD /[a-z]+/
%token-pattern REST /#.*/
%token-pattern NL /\n/
%token-pattern OTHER /[^ -~\n]+/
%%
s: item | s item;
item: WORD | REST | NL | OTHER;
```

### lex-dialect

- scan: state 0 (after the start) with input "@\n": selected ANY although it does not match
- scan: state 8 (after NUM) with input "@\n": selected ANY although it does not match
- run: "ab_9->": expected NAME(ab_9) r5 r1 ARROW(->) r7 r2 $end() ok, got NAME(a) r5 r1 NAME(b) r5 r2 NAME(_) r5 r2 NUM(9) r3 r2 ARROW(->) r7 r2 $end() ok
- run: "$ab@c": expected REF($ab) r9 r1 ANY(@c) r8 r2 $end() ok, got REF($a) r9 r1 NAME(b) r5 r2 ANY(@c) r8 r2 $end() ok
- run: "_0": expected NAME(_0) r5 r1 $end() ok, got NAME(_) r5 r1 NUM(0) r3 r2 $end() ok
- fallback: "@\n": expected $undefined(@), got ANY(@\n)
- fallback: "_0\u0000": expected $undefined(\x00), got NUM(0)
- fallback: "_0\xFF": expected $undefined(\xFF), got NUM(0)

```yacc
//! purpose: Each notation of patterns accepts the texts which its definition says
//! requirements: LEX-01 PREC-02
//! verdict: accept
//! golden: "0x1f" => HEX | ok
//! golden: "10.5" => NUM | ok
//! golden: "10." => NUM $undefined | error@2
//! golden: "ab_9->" => NAME ARROW | ok
//! golden: "\"a\\\"b\"" => STR | ok
//! golden: "$ab@c" => REF ANY | ok
%token-pattern NUM /[0-9]+(\.[0-9]+)?/
%token-pattern HEX /0x[0-9a-f]+/
%token-pattern NAME /[a-z_]\w*/
%token-pattern STR /"([^"\\\n]|\\.)*"/
%token-pattern ARROW /->|=>/
%token-pattern ANY /@./
%token-pattern REF /\${NAME}/
%lex-prec NUM -~ HEX
%%
s: item | s item;
item: NUM | HEX | NAME | STR | ARROW | ANY | REF;
```

### lex-no-pattern

- verdict: accepted a grammar which must be refused (a declaration or a pattern is invalid)

```yacc
//! purpose: A token which is used in a rule but has no pattern is refused
//! requirements: LEX-05
//! verdict: reject
%token B
%token-pattern A /a/
%%
s: A B;
```

### lr-after-shifts

- ties: does not report the candidate IF and ID

```yacc
//! purpose: States are split early enough if a difference shows up only after several shifts
//! requirements: LR-04
//! verdict: accept
//! golden: "pxyxyif" => P X Y X Y IF | ok
//! golden: "qxyxyif" => Q X Y X Y ID | ok
%token-pattern P /p/
%token-pattern Q /q/
%token-pattern X /x/
%token-pattern Y /y/
%token-pattern IF /if/
%token-pattern ID /[a-o]+/
%lex-prec ID <~ IF
%%
s: P n IF | Q n ID;
n: X Y X Y;
```

### lr-chain

- ties: does not report the candidate IF and ID

```yacc
//! purpose: Scanner results stay separate for each context after a chain of rules with one symbol
//! requirements: LR-03 LR-04
//! verdict: accept
//! note: If the states are merged, no conflict is reported because of the `%lex-prec`, and "if" is always IF
//! golden: "p x if" => P X IF | ok
//! golden: "q x if" => Q X ID | ok
//! golden: "q x y if" => Q X Y ID | ok
%token-pattern P /p/
%token-pattern Q /q/
%token-pattern X /x/
%token-pattern Y /y/
%token-pattern IF /if/
%token-pattern ID /[a-o]+/
%token-pattern YYLAYOUT / +/
%lex-prec ID <~ IF
%%
s: P n1 IF | Q n1 ID;
n1: n2;
n2: X | X Y;
```

### lr-nonassoc

- actions: timing: state 8 (after N PLUS N): expected reads_token, got reduces_first
- run: "n+n=n+n": expected N(n) r4 PLUS(+) N(n) r4 EQ(=) r3 N(n) r4 PLUS(+) N(n) r4 $end() r3 r2 r1 ok, got N(n) r4 PLUS(+) N(n) r4 r3 EQ(=) N(n) r4 PLUS(+) N(n) r4 r3 $end() r2 r1 ok
- run: "n+n": expected N(n) r4 PLUS(+) N(n) r4 $end() r3 r1 ok, got N(n) r4 PLUS(+) N(n) r4 r3 $end() r1 ok
- run: "n+n+n": expected N(n) r4 PLUS(+) N(n) r4 PLUS(+) r3 N(n) r4 $end() r3 r1 ok, got N(n) r4 PLUS(+) N(n) r4 r3 PLUS(+) N(n) r4 r3 $end() r1 ok
- error: "n+nn": expected N(n) r4 PLUS(+) N(n) r4 N(n) error@3, got N(n) r4 PLUS(+) N(n) r4 r3 N(n) error@3
- error: "n+n=": expected N(n) r4 PLUS(+) N(n) r4 EQ(=) r3 $end() error@4, got N(n) r4 PLUS(+) N(n) r4 r3 EQ(=) $end() error@4
- error: "n+n+": expected N(n) r4 PLUS(+) N(n) r4 PLUS(+) r3 $end() error@4, got N(n) r4 PLUS(+) N(n) r4 r3 PLUS(+) $end() error@4

```yacc
//! purpose: A token which `%nonassoc` turns into an error is accepted neither by a reduction nor by a shift
//! requirements: LR-02 LR-08 ERR-05 ERR-06 ACC-02
//! verdict: accept
//! golden: "n=n" => N EQ N | ok
//! golden: "n=n=n" => N EQ N EQ | error@3
//! golden: "n+n=n+n" => N PLUS N EQ N PLUS N | ok
%token-pattern N /n/
%token-pattern EQ /=/
%token-pattern PLUS /\+/
%nonassoc EQ
%left PLUS
%%
s: e;
e: e EQ e | e PLUS e | N;
```

### lr-nullable

- ties: does not report the candidate IF and ID

```yacc
//! purpose: Scanner results stay separate for each context after the reduction of an empty rule
//! requirements: LR-04 SCAN-05
//! verdict: accept
//! golden: "pxif" => P X IF | ok
//! golden: "qxif" => Q X ID | ok
//! golden: "qxyyif" => Q X Y Y ID | ok
%token-pattern P /p/
%token-pattern Q /q/
%token-pattern X /x/
%token-pattern Y /y/
%token-pattern IF /if/
%token-pattern ID /[a-o]+/
%%
s: P n IF | Q n ID;
n: X opt;
opt: %empty | Y opt;
```

### lr-precedence

- actions: timing: state 4 (after A A): expected reads_token, got reduces_first
- run: "aaa": expected A(a) A(a) A(a) r3 r1 $end() ok, got A(a) A(a) r3 A(a) r1 $end() ok
- error: "aaaa": expected A(a) A(a) A(a) r3 r1 A(a) error@3, got A(a) A(a) r3 A(a) r1 A(a) error@3
- error: "aa": expected A(a) A(a) $end() error@2, got A(a) A(a) r3 $end() error@2
- error: "aab": expected A(a) A(a) B(b) error@2, got A(a) A(a) r3 B(b) error@2

```yacc
//! purpose: A grammar whose conflicts are resolved by precedence behaves like canonical LR(1), too (the form which motivated the paper on IELR(1))
//! requirements: LR-01
//! verdict: accept
//! golden: "aaa" => A A A | ok
//! golden: "aaaa" => A A A A | error@3
//! golden: "bab" => B A B | ok
//! golden: "baab" => B A A B | ok
%token-pattern A /a/
%token-pattern B /b/
%left A
%%
s: A n A | B n B;
n: A | A A;
```

### lr-recursion

- ties: does not report the candidate IF and ID

```yacc
//! purpose: Scanner results stay separate for each context after repeated left or right recursion
//! requirements: LR-04 LR-08
//! verdict: accept
//! golden: "pxxyif" => P X X Y IF | ok
//! golden: "qxxyif" => Q X X Y ID | ok
//! golden: "qyzzif" => Q Y Z Z ID | ok
%token-pattern P /p/
%token-pattern Q /q/
%token-pattern X /x/
%token-pattern Y /y/
%token-pattern Z /z/
%token-pattern IF /if/
%token-pattern ID /[a-o]+/
%%
s: P n IF | Q n ID;
n: X n | m;
m: Y | m Z;
```

### lr-same-winner

- ties: does not report the candidate IF and ID

```yacc
//! purpose: Contexts with different rivals but the same best match are not split
//! requirements: LR-05 LR-03
//! verdict: accept
//! lalr-states: 12
//! states: 12
//! canonical-states: 14
//! golden: "pxif" => P X ID | ok
//! golden: "qxif" => Q X ID | ok
//! note: ID wins for "if" in both contexts, so that accepting IF or not does not change the scanner result
%token-pattern P /p/
%token-pattern Q /q/
%token-pattern X /x/
%token-pattern Y /y/
%token-pattern IF /if/
%token-pattern ID /[a-o]+/
%lex-prec IF << ID
%%
s: P n ID | P n IF | Q n ID;
n: X | X Y;
```

### res-unreachable

- verdict: refused a grammar which must be accepted: Unresolved PSLR lexical conflicts

```yacc
//! purpose: A conflict in a state which became unreachable because precedence removed a shift is not reported
//! requirements: RES-04
//! verdict: accept
//! golden: "xt" => X T | ok
//! golden: "xta" => X T A | error@2
%token-pattern X /x/
%token-pattern T /t/
%token-pattern A /a/
%token-pattern B /a/
%left T
%%
s: short T | X T suffix;
short: X %prec T;
suffix: A | B;
```

### tie-candidates

- ties: does not report the candidate IF and ID

```yacc
//! purpose: Pairs which conflict and of which some state accepts only one are reported
//! requirements: TIE-04
//! verdict: accept
//! golden: "pif" => P IF | ok
//! golden: "qif" => Q ID | ok
%token-pattern P /p/
%token-pattern Q /q/
%token-pattern IF /if/
%token-pattern ID /[a-o]+/
%token-pattern N /0/
%token-pattern M /1/
%%
s: P IF N | P IF | Q ID M | Q ID;
```

### tie-closure

- ties: reported A and C, which are no candidate

```yacc
//! purpose: Ties are symmetric and transitive, and tied tokens are added to acc
//! requirements: TIE-01 TIE-02
//! verdict: accept
//! golden: "pint" => P INT | error@1
//! golden: "pin" => P ID | ok
//! golden: "qa" => Q C | error@1
//! golden: "qint" => Q INT | error@1
//! note: Only A is accepted after Q. The ties A-B and B-C add C, and "a" is a C
%token-pattern P /p/
%token-pattern Q /q/
%token-pattern INT /int/
%token-pattern ID /[int]+/
%token-pattern A /a/
%token-pattern B /b/
%token-pattern C /a|c/
%lex-tie INT ID
%lex-tie A B
%lex-tie B C
%lex-prec ID <~ INT
%lex-prec A <- C
%%
s: P ID | Q A | B INT | C;
```

### tie-contradiction

- verdict: accepted a grammar which must be refused (a declaration or a pattern is invalid)

```yacc
//! purpose: `%lex-no-tie` for a pair which is tied through other tokens is refused
//! requirements: TIE-06
//! verdict: reject
%token-pattern A /a/
%token-pattern B /[ab]/
%token-pattern C /c/
%lex-prec B <~ A
%lex-tie A C
%lex-tie C B
%lex-no-tie A B
%%
s: A | B | C;
```

### tie-sets

- scan: state 1 (after X) with input "a": expected A, got Z
- run: "xa": expected X(x) A(a) r1 $end() ok, got X(x) Z(a) error@1
- error: "xa!": expected X(x) A(a) r1 $undefined(!) error@2, got X(x) Z(a) error@1
- error: "xaa": expected X(x) A(a) r1 Z(a) error@2, got X(x) Z(a) error@1
- error: "xab": expected X(x) A(a) r1 A2(b) error@2, got X(x) Z(a) error@1

```yacc
//! purpose: A tie of sets covers only conflicting pairs, and a tie of tokens needs no conflict
//! requirements: TIE-03
//! verdict: accept
//! golden: "xa" => X A | ok
//! golden: "yz" => Y Z | error@1
//! golden: "xb" => X A2 | error@1
//! note: A and M do not conflict, so that the sets do not tie them. If they did, "xa" would be a Z because of the ties through M
%token-pattern X /x/
%token-pattern Y /y/
%token-pattern A /a|b/
%token-pattern A2 /b/
%token-pattern M /m/
%token-pattern Z /a|z/
%symbol-set group A A2 M
%lex-tie group group
%lex-tie M Z
%lex-prec A <- Z
%lex-prec A <- A2
%%
s: X A | Y M | A2 | Z;
```

### tie-specificity

- scan: state 4 (after T) with input "d": expected D1, got D2
- run: "td": expected T(t) D1(d) r4 $end() ok, got T(t) D2(d) error@1
- error: "td!": expected T(t) D1(d) r4 $undefined(!) error@2, got T(t) D2(d) error@1
- error: "tda": expected T(t) D1(d) r4 A2(a) error@2, got T(t) D2(d) error@1
- error: "tdb": expected T(t) D1(d) r4 B2(b) error@2, got T(t) D2(d) error@1

```yacc
//! purpose: The more specific declaration is preferred, in the order yyall, two sets, a token and a set, two tokens
//! requirements: TIE-05 TIE-02
//! verdict: accept
//! golden: "pa" => P A2 | error@1
//! golden: "qb" => Q B2 | error@1
//! golden: "rc" => R C2 | error@1
//! golden: "td" => T D1 | ok
//! golden: "we" => W E2 | error@1
//! note: If a pair is tied, the token with 2 is selected and is an error. Otherwise the one with 1 is selected
%token-pattern P /p/
%token-pattern Q /q/
%token-pattern R /r/
%token-pattern T /t/
%token-pattern W /w/
%token-pattern A1 /a/
%token-pattern A2 /a/
%token-pattern B1 /b/
%token-pattern B2 /b/
%token-pattern C1 /c/
%token-pattern C2 /c/
%token-pattern D1 /d/
%token-pattern D2 /d/
%token-pattern E1 /e/
%token-pattern E2 /e/
%symbol-set a_left A1
%symbol-set a_right A2
%symbol-set b_left B1
%symbol-set b_right B2
%symbol-set c_right C2
%symbol-set d_left D1
%symbol-set d_right D2
%lex-tie a_left a_right
%lex-tie B1 b_right
%lex-no-tie b_left b_right
%lex-tie C1 C2
%lex-no-tie C1 c_right
%lex-no-tie D1 D2
%lex-tie d_left d_right
%lex-tie yyall E1
%lex-no-tie yyall yyall
%lex-prec A1 <- A2
%lex-prec B1 <- B2
%lex-prec C1 <- C2
%lex-prec D1 <- D2
%lex-prec E1 <- E2
%%
s: P A1 | Q B1 | R C1 | T D1 | W E1 | A2 | B2 | C2 | D2 | E2;
```

### tie-split

- scan: state 5 (after Q X) with input "b": expected B, got C
- run: "qxb": expected Q(q) X(x) B(b) r4 r2 $end() ok, got Q(q) X(x) C(b) error@2

```yacc
//! purpose: The condition for merging states takes tokens into account which ties add
//! requirements: LR-07
//! verdict: accept
//! golden: "qxb" => Q X B | ok
//! golden: "pxb" => P X C | error@2
//! golden: "qxyb" => Q X Y B | ok
%token-pattern P /p/
%token-pattern Q /q/
%token-pattern R /r/
%token-pattern X /x/
%token-pattern Y /y/
%token-pattern A /a/
%token-pattern B /b/
%token-pattern C /b/
%lex-tie A C
%lex-prec B <- C
%%
s: P n A | Q n B | R C;
n: X | X Y;
```

### tie-token-set

- scan: state 1 (after X) with input "m": expected M, got W
- run: "xm": expected X(x) M(m) r1 $end() ok, got X(x) W(m) error@1
- error: "xm!": expected X(x) M(m) r1 $undefined(!) error@2, got X(x) W(m) error@1
- error: "xma": expected X(x) M(m) r1 Z(a) error@2, got X(x) W(m) error@1
- error: "xmm": expected X(x) M(m) r1 W(m) error@2, got X(x) W(m) error@1

```yacc
//! purpose: A tie of a token and a set covers only conflicting pairs, too
//! requirements: TIE-03 TIE-01
//! verdict: accept
//! golden: "xm" => X M | ok
//! golden: "ya" => Y Z | error@1
//! note: A and M do not conflict, so that they are not tied. If they were, W would be added and the "m" of "xm" would be a W
%token-pattern X /x/
%token-pattern Y /y/
%token-pattern A /a/
%token-pattern M /m/
%token-pattern Z /a|z/
%token-pattern W /m|w/
%symbol-set group M Z
%lex-tie A group
%lex-tie A W
%lex-prec A <- Z
%lex-prec M <- W
%%
s: X M | Y A | Z | W;
```
