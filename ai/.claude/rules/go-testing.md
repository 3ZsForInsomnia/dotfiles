---
paths:
  - "**/*_test.go"
---

# Go testing

- Every endpoint has integration test coverage, individually or as part of a group of endpoints.
- Default to table-driven tests for unit tests. Use `t.Run` subtests to group cases.
- Use external test packages (`package foo_test`) to test the public interface. Use internal packages only when private functions need direct testing.
- Call `t.Parallel()` at the top of tests that are safe to run concurrently (no shared mutable state, no global side effects).
- Code that exists only for tests lives in `export_test.go` for the package's own tests, or in a `<pkg>test` package (like `httptest`) for other packages' tests, never as an export of a production file. Tooling that reads production code, such as dead-code detection, treats those exports as unused.
