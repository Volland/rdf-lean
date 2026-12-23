## Context

- `add-elpi-rule-search` searches domain rules and finds missing facts; its answers are checked by `checkQuery`.
- The checker makes the answers of any search safe. The search program itself still runs on the user's machine.

## Goals / Non-Goals

**Goals:** a user's own search program, with no effects beyond time and memory; verdicts that do not depend on it.

**Non-Goals:** finders through the MCP server or the gate; a limit on memory.

## Decisions

### User finders run without effects

`--finder file.elpi` loads a program that defines either or both of:

```
finder.solve   : triple -> list step -> prop.    % step Rule Premises Conclusion
finder.missing : triple -> list triple -> prop.
```

It reads the data through the same `rdf.*` builtins as the driver. Lean builds a certificate from the proposed steps, or confirms the proposed missing facts as for built-in abduction; the checker decides. A finder that proposes nothing, or something the checker rejects, is followed by the built-in search, so a finder can save work but not change which queries are proven, within the budgets.

The finder is loaded with lean-elpi's pure API (`Program.load`, `Builtin Id`). In v0.3.3 that API resolves `accumulate` against the embedded libraries only, and its builtins have no file, process, network or environment access; `print` is buffered and goes to stderr, and `gettimeofday` reads a clock. What is left is time and memory: steps are bounded by fuel, and a wall-clock limit stops the finder, since one builtin call can be long. The finder therefore runs in a child process of the same executable, which can be killed while the built-in search goes on.

- motivated_by [[decisions#User finders run without effects]].
- **Alternative rejected:** the `IO` or `MetaM` builtins of `Elpi.Solver`. They would let a finder call registered effects on the user's machine.
- **Alternative rejected:** a finder that replaces the built-in search. "Not derived" would then depend on somebody's heuristic.

## Constraints

- [[constraints#lean-elpi has no dependencies]] and the pinned release v0.3.3 (must).

## Risks / Trade-offs

- **A finder can use up time or memory.** → Fuel and a wall-clock limit; memory has no limit of its own, and the docs say so. Finders are given on the command line only, never named by data, rules or a query.
