## Context

What exists:

- `compileRule` turns a `Rule` into one `rdf.step` clause per premise position. `Saturate.lean` drives semi-naive rounds: terms are interned integers, facts are Lean builtins over hash indexes, and Elpi does the joins.
- `Certify.lean` reads a certificate for a query back from the closure.
- lean-elpi v0.3.3 is an Elpi engine in Lean, with `pi`, `=>`, constraints and a lazy API. Its sources and documentation mention no tabling of user predicates.

```
 query q, rules R, regime S                      untrusted | trusted
        |                                                  |
   demand transformation (Lean) --> rdf.step clauses       |
        |                              |                   |
        |                     Elpi joins, round by round   |
        |                              |                   |
        +--------- closure of the demanded facts ----> certificate --> checkQuery (S ++ R)
                                       |                   |               |
                        not derived: abduce H ----> certificate over g+H --> same checker
```

## Goals / Non-Goals

**Goals:** domain rules in Elpi; work proportional to what the query needs; missing facts with certificates; no new trusted code.

**Non-Goals:** negation (`add-stratified-rules`); shipping Elpi in the release tarballs; replacing `leanrdf-decide`, which also refutes; finders through the MCP server or the gate; a theorem that the search is complete.

## Decisions

### Demand by transformation, not backward chaining

The rules are rewritten for the query in Lean (magic sets), and the existing forward driver runs the result. A demand is a pattern of bound and free positions with its bound values: the query `ex:dave ex:mayRead ex:spec42` demands `(ex:dave, ex:mayRead, ex:spec42)`, the rule `nda-holder-reads-design-docs` turns this into the demands `(ex:dave, rdf:type, ex:NDAHolder)` and `(ex:spec42, rdf:type, ex:DesignDoc)`, and so on. A clause fires only when its head is demanded.

- motivated_by [[decisions#Elpi finds, Lean checks]].
- **Alternative rejected:** resolution on `prove Goal Proof` clauses, the idiomatic λProlog program. RDFS subclass rules and recursive domain rules are left-recursive and cyclic, so it loops; without tabling, a visited list ends the loops at the price of exponential repetition.
- **Alternative rejected:** wait for tabling in lean-elpi. It would make the resolution program viable, and the certificate interface would not change, so it can replace the transformation later.

### Certificates name the user's rules

Each transformed clause keeps the number of the rule it came from and marks its demand premise. Read-back drops demand facts and demand premises, so a certificate has only nodes of `S ++ R`, exactly as saturation gives. A mistake here is a rejected certificate.

### Demand may fall back to saturation

When a premise has no bound position after the premises before it (`?s ?p ?o`), its demand is "everything" and the search is full saturation for that part. RDFS rules with a variable predicate are ordered so that the schema triple binds the predicate first.

### Missing facts are found over declared predicates

Abduction runs the rules backwards from the failed query and stops at triples whose predicate the user named with `--abduce`. A solution is a set `H` of such triples, minimal under inclusion. Every `H` is confirmed: a certificate for `q` from `g ∪ H` must pass `checkQuery`.

Here Elpi's own search fits: the demanded facts already derived are looked up as facts, recursion is cut at a depth bound, unbound variables are logic variables, and constraints carry the comparisons over them. A variable left unbound becomes a fresh blank node ("some NDA"), written with the comparisons it must satisfy.

- **Alternative rejected:** abduce any triple. The query itself is always a solution, and so is every permission.
- **Alternative rejected:** read missing facts off the countermodel. It says what is false in one model, not what would help.

### Missing facts are never a "yes"

`q` does not follow from the data, so the verdict is `not-derived` with exit 1 and a `missing` list. The certificate of each `H` has an envelope whose graph digest is that of `g ∪ H`, so it cannot be presented for `g`.

- motivated_by [[decisions#The envelope is untrusted metadata]].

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

### A command line in the Elpi package

`leanrdf-rules` lives in `elpi/`. Its output, a certificate, is checked by the released `leanrdf-check --axioms`.

- motivated_by [[decisions#Release the checkers, not the Elpi tools]].

## Constraints

- [[constraints#lean-elpi has no dependencies]] and the pinned release v0.3.3 (must).
- Termination: demands and facts range over the terms of data, query and rules, so the rounds end; rules that build triple terms are bounded by the step budget, as today (must).

## Risks / Trade-offs

- **Demand can cost more than it saves on small data.** → `--search saturate` keeps the old way; the benchmark records both.
- **Many minimal sets.** → A limit on sets and on facts per set, smallest first; the output says when it was cut.
- **Suggested facts could be read as advice to forge data.** → Only predicates the caller names are suggested, and the output calls them facts that are missing, not facts that hold.

- **A finder can use up time or memory.** → Fuel and a wall-clock limit; memory has no limit of its own, and the docs say so. Finders are given on the command line only, never named by data, rules or a query.

## Open Questions

- Should `leanrdf-decide` get the demand transformation in Lean, so that the released tools have it without Elpi? The transformation is written in Lean to keep this open.
