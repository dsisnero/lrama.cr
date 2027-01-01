# U0 unchanged upstream RSpec environment

The user approved SimpleCov 1.3.2 installation after the earlier automatic-review
rejection. [Installation](simplecov-install.txt) succeeds in the ergonomics workspace's
`temp/vendor-rspec-gems`, with gem metadata cache also under `temp/`. No global gems,
lockfiles, project dependency versions or vendor files were updated. Seven already-installed pure
Ruby RSpec/diff-lcs packages are reused through read-only symlinks in that temporary
home; incompatible Ruby 4.0 native extensions are excluded from the test environment.
[Loaded versions/paths](environment.json), [reused packages](reused-gems.json) and
[exact commands/environment](commands.json) preserve the setup.

The unchanged frozen `15a5a018` parser, grammar and symbol-resolver specs pass:
[311 examples, zero failures](focused.txt). No upstream specs were edited.
This supplements the accepted bounded native type-registry checkpoint; source-only
RSpec success does not certify additional native behavior or stale claims.

After the user asked to continue, the pending temporary `railroad_diagrams` 1.1.0
installation succeeds ([install log](railroad-install.txt)); global gems and project
lockfiles remain unchanged. [Complete loaded environment](environment-complete.json)
records both approved temporary packages and retained RSpec libraries.

The [full unchanged frozen-source suite](full.txt) passes with **1,673 examples,
zero failures, one pending**. The pending upstream guard requires Bison 3.8+ for
its grammar-printer compatibility check; the [host version](bison-version.txt) is `/usr/bin/bison` 2.3 and
no installed Homebrew Bison. This case did not execute and is not claimed passing.
No Bison download or dependency update was performed. The earlier
[missing-dependency load error](full-load-error.txt) remains historical evidence;
its zero executed examples are not a passing run.

An initial invocation without explicit `spec` discovered zero examples and is not
counted as a passing full suite. The retained commands always name the focused files
or the full `spec` directory. Older broad GEM_PATH runs emitted irrelevant ABI
warnings; the recorded final environment avoids those warnings without filtering
output or changing source expectations.

Full U0 assessment/migration and main acceptance remain open; the eight bounded
receipts and 329 pending stale claims are unchanged. The next source/native assessment
remains `Context#compute_yydefact` in the [active packet](../../handoff/vendor/ASSESSMENT.md).

[Documentation gates](gates.json) pass on both checkouts: preflight, lint, default
specs and real configured inventory. Isolated lint/default: 254/2,381; ergonomics:
283/1,930. Each canonical inventory remains 1,982 rows with 17 known warnings.
No implementation, policy, vendor, lockfile or ledger/export status changed.

The isolated qualification evidence is committed on `chore/vendor-main-update`
at `8f6bff779360e1453d86b8dbaa68b6d21945eaf9`. Ergonomics mirrors documentation only.

After recording the full-suite result, both [isolated](final-candidate-inventory.txt)
and [ergonomics](final-root-inventory.txt) inventory gates pass again. Native code,
locked dependencies, canonical exports and reviewed Porting policies are unchanged;
the preceding eight native/documentation gates remain applicable.
