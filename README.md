<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="assets/brand/leuko-logo-dark.svg">
    <img src="assets/brand/leuko-logo-light.svg" width="128" alt="Leuko">
  </picture>
</p>

<h1 align="center">An immune system for your codebase.</h1>

A lightweight architecture checker for Blood that detects forbidden dependencies and cyclic imports before they reach your main branch.

Leuko checks which directories depend on each other. You can enforce a policy across a whole package or check only the dependencies a change introduces. The second approach lets you prevent new violations while you work through existing ones.

## Build and run

Use [Blood](https://blood-lang.org/) on your PATH. Leuko was tested with Blood 0.0.30 (`#76630ce8`). For Git comparisons, you also need Git, Bash, tar, mktemp, mkdir and rm.

From the root of a Leuko checkout, build the CLI and check Leuko against [its own policy](leuko.json):

```sh
blood build -o leuko
blood map --deps --json | ./leuko check
```

A clean run reports zero violations and exits with status 0. To check another project, copy the `leuko` executable to a directory on your PATH. Run the following commands from the target package root.

## Define a policy

Suppose the application can call both the domain and storage layers, but the domain must stay independent of storage. Save this as `leuko.json` next to `package.blood`:

```json
{
  "allow": [
    { "source": "app", "targets": ["domain", "storage"] },
    { "source": "storage", "targets": ["domain"] }
  ],
  "cycles": true
}
```

Each rule allows direct dependencies from one directory to its targets. Paths are case-sensitive and relative to the package root. Every unlisted direction is forbidden. Set `cycles` to `true` to flag cycles even when all their edges are allowed. Cycle detection is off by default.

## Choose what to check

### All dependencies

```sh
blood map --deps --json | leuko check
```

With the policy above, a package whose only dependency is `app -> domain` passes. If you add a dependency from `domain` to `storage`, Leuko exits with status 1 and reports:

```text
Forbidden: domain -> storage
Checked 2 dependencies, 1 violations
Cycle groups: 0
```

### Changes since a Git revision

```sh
leuko check-diff HEAD
```

This compares the current working tree, including uncommitted changes, with the last commit. Replace `HEAD` with a local branch, tag or commit ID to choose a different baseline. Leuko maps the specified commit in a temporary directory. Both versions must be readable by the installed Blood compiler.

### Changes since a saved map

If you don't have a Git baseline, save a map before editing:

```sh
blood map --deps --json > ../base.json
```

After editing, compare the current map with the saved one:

```sh
blood map --deps --json | leuko check-new ../base.json
```

Both comparison commands check newly added dependencies against the current policy. With cycle detection enabled, they also report new cycles and existing cycles that grow or merge.

## Policy overrides and limits

- Append `--policy FILE` to any check to replace `leuko.json` for that run. Relative paths resolve from the working directory.
- Leuko checks directory edges reported by Blood. It cannot see dependencies within one directory. An empty local graph or an incomplete map fails the check.
- A forbidden edge or a reported cycle returns status 1. Invalid input and failed Git or Blood commands also return a nonzero status. Check the diagnostic to identify the cause.

See [How Leuko works](docs/architecture.md) for map limits, cycle reporting and the verification workflow.

## Contributing

See [Contributing](CONTRIBUTING.md) for local checks and pull requests. Please [report security issues privately](SECURITY.md).

## License

Leuko's source code, documentation and logo assets are available under the [MIT License](LICENSE).
