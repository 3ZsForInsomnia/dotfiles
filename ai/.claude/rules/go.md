---
paths:
  - "**/*.go"
---

# Go

## Style

- Prefer `any` over `interface{}`.
- Pass `golangci-lint` with no new issues introduced.
- Lightly functional, within idiomatic Go: small named functions, pure where practical, and returning new values rather than mutating arguments. Use the standard `slices` and `maps` packages; don't introduce generic map/filter helper libraries.
- Set a deadline on every outbound call, and decide up front whether the caller degrades or fails when the dependency is down.

## Context

- A function that does I/O or can block takes `ctx context.Context` as its first parameter and
  passes it to everything it calls. Create a root context only in `main`, CLI entry points, tests
  (`t.Context()`), and setup that lives as long as the process. A library never creates its own.
- When a framework wraps the request in its own context type, pass the standard request context
  (`r.Context()`) downstream rather than the framework's object.
- Work that has to finish after the request ends runs on
  `context.WithTimeout(context.WithoutCancel(ctx), <named timeout>)`: not on the request's
  context, which is cancelled when the client hangs up, and not on `context.Background()`, which
  drops the trace and request values.
- Narrow a deadline by deriving from the incoming context. Fan out with `errgroup.WithContext`. A
  loop or poll checks `ctx.Err()` or selects on `ctx.Done()`.
- Context values carry request-scoped data only, under an unexported key type with typed
  accessors; never optional parameters or dependencies. Don't store a context in a struct.
- Where a project uses golangci-lint, enable `noctx`, `contextcheck`, `containedctx`, and
  `fatcontext`.
