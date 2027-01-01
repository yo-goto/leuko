# Architecture Guard

The executable in `main.blood` constructs a demonstration input and prints the result. The functions under `core/` share the `guard.core` namespace. They accept in-memory values and require no external I/O. File boundaries organize responsibilities within that namespace.

## Comparing two revisions

1. Use `build` in `graph.blood` for paths and directed edges, or `snapshot` in `content.blood` when file contents are available. Edges point from the importer to the dependency. Keep isolated files in the input.
2. Call `diff` for graphs or `diff_content` for snapshots. Both entry points live in `pipeline.blood`. Supply explicit path pairs as needed.
3. Read the module changes and edge changes from `Changes`. Call `by_module` in `impact.blood` for an optional index of incoming and outgoing changes.

## Correspondence and comparison

`identity.blood` validates explicit pairs and matches remaining identical paths. Explicit pairs take precedence even when two files exchange paths. With snapshots, `content.blood` also matches remaining files when the full text occurs exactly once in each snapshot. Whitespace matters. Keeping the text as a map key costs memory proportional to the input size.

`diff.blood` receives the resolved alignment. It translates both endpoints before checking for an edge in the opposite graph. Added edges use head paths and removed edges use base paths. A moved file can therefore change location without changing any edge. The impact index maps both paths to the same row.

Run `blood check`, `blood lint`, `blood test`, and `blood test --release` from the package root. Run `blood run` for the demonstration. Verified with Blood 0.0.30 (#76630ce8).
