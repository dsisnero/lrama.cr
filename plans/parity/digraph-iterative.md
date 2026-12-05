# Iterative Digraph traversal — complete

Baseline: ruby/lrama v0.8.0-193-g6e5d75d9
(`6e5d75d9679195e0973e87b7d0736da0dfb6549c`).

Ported the current source's explicit traversal frames, replacing native recursive
calls. A separate stack continues to track unfinished strongly connected
components. A frame retains the current node, component depth and successor index;
returning from a successor performs the same ordered attribute union and low-link
update before advancing. Component completion still shares its result with all
component members. `finish_component` holds that unchanged native completion code.

`spec/digraph_spec.cr` ports all four current upstream examples: empty graph,
cycles/shared dependencies with exact Array union order, 10,000-node chain and
10,000-node cycle. Native tests add a 100,000-node chain and Set attributes with
SCC result identity, input preservation and repeated compute. The recursive
implementation passed the first four but exited with stack overflow (status 11)
on the 100,000-node chain. All six now pass.

Native lint (156 files), full/default and Logos suites (907 examples each), build,
generated lexer integration, Alys and regex inventory pass. The unchanged Ruby
Digraph/Bitmap/resolver suites pass 49 examples combined (four Digraph examples).
Existing state consumers use the same Digraph API and require no changes.

The three method rows are ported; class and namespace rows remain partial for
native generic type constraints, Int32 completion/index domain and absent-base
KeyError semantics versus dynamic Ruby values. This feature introduces no new
representation divergence. The native completion sentinel remains Int32::MAX.

Next implementation area: LALR/IELR changes from the existing upgrade evidence.
Use the current engine, port changed behavior and upstream specs, and keep the
resolver re-audit deferred as requested. Bitmap storage is a separate question:
current Set membership/union behavior is retained by this port.

Subsequent storage changes: the [packed experiment](packed-bitmaps.md) was
[reverted for runtime priority](bitmap-speed-priority.md). The current backend
is Set(Int32); generic Digraph behavior is unchanged.
