# Architecture Guard

The entry point in `cli/main.blood` handles standard I/O. Each directory under `core/` has its own namespace, such as `guard.core.graph`. Core functions take in-memory values and require no external I/O.

## Check this repository

Run `./verify.sh` from the package root before merging. It runs the compiler, lint, both test modes and the full dependency check. Any failing command stops verification.

To run just the dependency check in Bash:

```sh
set -eo pipefail
blood map --deps --json | blood run -- check
```

The adapter in `adapters/blood/` decodes the map and builds a graph of directed directory dependencies. It skips edges originating inside the package cache. It rejects empty local graphs, skipped inputs and mismatched dependency totals. The command accepts up to 16 MiB on standard input.

The allowlist in `guard.json` describes direct dependencies. The evaluator in `core/policy/` reports each unlisted direction. A clean check exits with zero. A violation or invalid input returns a nonzero status. Run this check separately from the compiler.

Only edges reported by Blood are visible. Blood 0.0.30 did not report references in the test files in our trial. The check cannot distinguish files in a single directory or detect isolated modules.

## Configure dependency rules

All three checks read `guard.json` from the working directory. Each entry permits direct imports from one source directory to the listed targets. Paths are exact, case-sensitive and relative to the package root. For example, this policy allows the application to use the domain and storage layers, and storage to use the domain layer.

```json
{
  "allow": [
    {"source": "app", "targets": ["domain", "storage"]},
    {"source": "storage", "targets": ["domain"]}
  ]
}
```

Unlisted directions are forbidden. An empty allow array denies every edge. Append `--policy FILE` to replace the entire allowlist for one invocation. Missing files, invalid JSON and invalid directory paths fail the check.

```sh
blood map --deps --json | blood run -- check --policy project.json
blood map --deps --json | blood run -- check-new base.json --policy project.json
blood run -- check-diff dev --policy project.json
```

### Standalone CLI

Build from the Architecture Guard root with Blood 0.0.30 (#76630ce8). Copy only the resulting executable to a directory on your PATH.

```sh
blood build -o guard
```

Run these commands from the target Git repository's package root. Both the default `guard.json` and relative `--policy` paths resolve there. Use a trusted PATH with Blood, Git, Bash, tar, mktemp, mkdir and rm available for Git comparisons.

```sh
cd /path/to/another-package
blood map --deps --json | guard check
guard check-diff HEAD --policy "policies/team rules.json"
```

For a saved baseline, run `blood map --deps --json > ../base.json` before editing. After editing, run `blood map --deps --json | guard check-new ../base.json`.

CI uses the proposed merge's policy, so review changes to `guard.json` alongside dependency changes.

## Detect dependency cycles

Set `"cycles": true` alongside `"allow"` in the policy to reject cycles even when every edge is allowed. This repository enables the check. Omitting the key or setting it to false keeps direction-only checks.

`check` reports each strongly connected component of two or more directories once. A line such as `Cycle: app, domain, storage` lists members in path order, not a traversal. The dependency summary counts forbidden directions separately. Either a forbidden direction or a reported cycle causes exit code 1.

`check-new` and `check-diff` use both complete graphs. They report a head group if any two members were not mutually reachable in the base. Adding a member or merging two groups counts as new. Splitting or shrinking a group, or adding an internal edge, does not. The core analysis respects explicit path mappings. The CLI matches identical paths only.

Run `./tests/cycle-cli.sh` to check all three commands against a temporary Git repository.

## Check newly added dependencies

From the repository root, compare a local Git revision with the current working tree, including uncommitted Blood files.

```sh
blood run -- check-diff dev
```

Use a branch, tag or commit ID. The command compares the specified commit directly, without computing a merge base. It runs an embedded Bash script, extracts a Git archive with tar into a temporary directory and runs the installed Blood compiler on both trees. The current map includes uncommitted changes. The temporary archive contents and maps are removed on exit. No checkout or fetch is needed. The base must contain a package that this compiler can map. Files excluded by Git archive and submodule contents are unavailable in the base. A missing revision or failed map returns a nonzero status.

Run `./tests/git-diff.sh` for Git integration and `./tests/standalone-cli.sh` for standalone use in a separate package.

To compare a saved map manually, save it in the base checkout, then run the comparison in the head checkout with the same Blood version.

```sh
set -eo pipefail
base=$(mktemp)
blood map --deps --json > "$base"
# Switch to the head checkout.
blood map --deps --json | blood run -- check-new "$base"
rm "$base"
```

The dependency summary counts added directory pairs only. The current allowlist applies to these pairs. Existing violations, removed dependencies and changes in reference counts do not fail this check. A renamed directory has a new path, so its dependencies are checked again. Both maps must pass the same validation as the full check. Use the full check to catch policy changes affecting unchanged edges.

## Comparing two revisions

1. Use `build` in `graph.blood` for paths and directed edges, or `snapshot` in `content.blood` when file contents are available. Edges point from the importer to the dependency. Keep isolated files in the input.
2. Call `diff` for graphs or `diff_content` for snapshots. Both entry points live in `pipeline.blood`. Supply explicit path pairs as needed.
3. Read the module changes and edge changes from `Changes`. Call `by_module` in `impact.blood` for an optional index of incoming and outgoing changes.

## Correspondence and comparison

`identity.blood` validates explicit pairs and matches remaining identical paths. Explicit pairs take precedence even when two files exchange paths. With snapshots, `content.blood` also matches remaining files when the full text occurs exactly once in each snapshot. Whitespace matters. Keeping the text as a map key costs memory proportional to the input size.

`diff.blood` receives the resolved alignment. It translates both endpoints before checking for an edge in the opposite graph. Added edges use head paths and removed edges use base paths. A moved file can therefore change location without changing any edge. The impact index maps both paths to the same row.

Run `blood run` for the demonstration. Verified with Blood 0.0.30 (#76630ce8).

## Continuous integration

GitHub Actions runs Architecture Guard on pull requests and pushes to `dev` and `main`. The macOS runner verifies the SHA-256 digest of the Blood 0.0.30 archive before installation.

For a pull request, `.github/check-pr.sh` compares the proposed merge with the exact base commit. A base without `package.blood` skips only the comparison, allowing the first package import. An unresolved base fails the job. Full verification runs even if the comparison fails, so existing violations also block a passing result. The Git and cycle integration tests run after successful checks.

Run `.github/check-pr.sh dev` from the repository root to reproduce the comparison against local dev.
