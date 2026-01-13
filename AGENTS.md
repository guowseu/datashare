# Repository Guidelines

## Project Structure & Module Organization
- Go module rooted here; primary binaries in `cmd/` (`syncthing`, `stdiscosrv`, `strelaysrv`, infra helpers). Shared packages live under `lib/` and `internal/` (protocol, discovery, config, fs, networking). Web UI assets sit in `gui/`. Packaging assets and service units are in `etc/` and `assets/`. Tests live alongside code plus end-to-end and regression suites in `test/`. Helper scripts and release utilities reside in `script/` and `meta/`.

## Build, Test, and Development Commands
- `go run build.go` builds the default `syncthing` binary into `./bin`; pass a target (e.g. `go run build.go stdiscosrv`) to build other services. Use `BUILDDEBUG=1` to see verbose build logs.
- `go test ./...` runs unit and integration tests; use `-run` or `-short` to focus during iteration. `go test -race ./...` is encouraged for concurrency-sensitive changes.
- `go vet ./...` and `go fmt ./...` (or `goimports`) should be clean before sending a PR. CI enforces formatting and vetting.

## Coding Style & Naming Conventions
- Go 1.24 module; follow Effective Go, Go Code Review Comments, and match surrounding brace/parenthesis style. Imports are grouped per `goimports` (std lib, then third-party). Package and file names are lower_snakecase; exported identifiers use GoCamelCase. Avoid gratuitous abbreviations and keep comments in full sentences where intent is non-obvious.

## Testing Guidelines
- Add tests with new behavior or bug fixes. Prefer table-driven tests for variations. Integration scenarios live under `test/`; keep them deterministic and clean up temp files. Name tests `TestThing` and helpers `testThingHelper` in the same package. Include coverage for edge cases affecting sync correctness, persistence, and networking.

## Commit & Pull Request Guidelines
- Use conventional commits in lowercase with scopes where meaningful, e.g. `feat(dialer): add env var to disable proxy fallback (fixes #123)`; include `(fixes #123)` for linked issues. Every commit must carry a DCO line: `Signed-off-by: Full Name <email>` matching your git config and AUTHORS entry.
- Open an issue before significant changes, describe the motivation in the PR, and summarize testing performed (commands, platforms). Include screenshots for GUI-facing changes. Favor small, focused PRs; rebasing is unnecessary since PRs are squash-merged.

## Security & Configuration Tips
- Never log secrets; scrub API keys and device IDs in tests and examples. Default configs and service files live under `etc/`; mirror their patterns for new deployments. For vulnerability reports, contact `security@syncthing.net` instead of filing a public issue.
