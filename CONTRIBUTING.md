# Contributing to Leuko

For a bug report, include the Blood version, a minimal directory layout and policy, the command you ran, and the expected and actual output. For security issues, use the [private reporting instructions](SECURITY.md).

## Set up a change

Start a topic branch from `dev` in your checkout. Use Blood 0.0.30 (`#76630ce8`), the version tested in CI. The integration tests also use Git, Bash, tar and standard Unix utilities. Run commands from the package root.

Keep changes focused. Include a regression test for a bug or a test of the observable behavior for a new feature. Update the [usage examples](README.md) if the CLI changes. The [architecture guide](docs/architecture.md) explains the boundary between the core and the CLI.

## Verify locally

```sh
./verify.sh
./tests/git-diff.sh
./tests/cycle-cli.sh
./tests/standalone-cli.sh
```

The first command runs the compiler checks, lint, tests in both build modes and Leuko's own dependency check. The integration scripts build temporary packages to exercise Git comparisons, cycle detection and use outside this repository.

## Open a pull request

Target `dev`. Describe the change, the checks you ran and any gaps. If you change `leuko.json`, explain why the new dependency direction is needed. CI evaluates the proposed merge with its updated policy.
