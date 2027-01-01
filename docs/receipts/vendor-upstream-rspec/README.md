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

The [full unchanged suite](full-load-error.txt) is blocked during loading by
`require "railroad_diagrams"` at `spec/lrama/diagram_spec.rb:4`. No examples execute;
this is one environment load error, excluded from behavioral Red/Green and passing
counts. Version 1.1.0 is pinned in the retained root `lrama/Gemfile.lock`. A separate
user approval is pending for installing that package into the same temporary home;
only SimpleCov has been authorized and downloaded in this step.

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
at `4f9bc836ebcd03dbce335e3e6d0575cad79b7674`. Ergonomics mirrors documentation only.
