## Context

- `XsdValue.compare?` (`LeanRDF/Xsd/Compare.lean`) compares values with SPARQL numeric promotion, including `double` and `float`. `compare_integer_iff`, `compare_decimal_iff` and `compare_integer_decimal` relate it to `Int` and `Rat`. `DateTime.compare?` (`LeanRDF/Xsd/DateTime.lean`) implements the XSD 1.1 partial order and gives `none` for an indeterminate pair; it has no proven specification.
- `add-d-entailment` gives `DValue` (`str | num (q : Rat) | bool | dateTime`) and `Literal.dvalue?`; `add-datatype-rules` gives the guards `valueIn` and `containsIllTyped` with their `Guard.render` cases, `guardGoal` lookups and Datalog predicates.
- lean-elpi's `cmp_term` orders only numbers and strings ([[constraints#cmp_term orders only numbers and strings]]), so the bridge cannot compare values in Elpi.

## Goals / Non-Goals

**Goals:**
- A comparison guard whose meaning is the order of the values an `XsdInterp` gives.
- A decision procedure for it, proven to agree.

**Non-Goals:**
- Comparisons of `double`, `float` or other unrecognized datatypes.
- Arithmetic in rules (sums, differences of dates). Rule heads still reuse body terms.
- Using comparisons in `rdfsRulesOver` or `rdfRulesOver`.

## Decisions

### Comparison guards over exact values

`Guard.valueCompare (op : CmpOp) (a b : GArg)`, with `CmpOp := lt | le | eq | ne | ge | gt` and `GArg := var n | lit l`. `Holds` is defined through the semantic order `DValue.Lt`: `<` on `Rat` for numbers, `false < true` for booleans, the code-point order for strings, and the XSD 1.1 partial order for `dateTime` (the timeline order when the pair is determinate). `eq` and `ne` are equality of values, not of literals, and hold only when both sides have values. `check` uses `DValue.compare?`, and `Guard.check_sound` covers it through `compare_decimal_iff` and a new `DateTime.compare?_spec`:

```
theorem DValue.compare?_spec :
    (DValue.compare? a b = some .lt ↔ DValue.Lt a b) ∧
    (DValue.compare? a b = some .eq ↔ a = b) ∧
    (DValue.compare? a b = some .gt ↔ DValue.Lt b a)
```

- **Alternative rejected:** reuse `XsdValue.compare?`, which promotes to floats for `double`. Doubles are not recognized, and float comparison is not proven.
- **Alternative rejected:** compare literals by their lexical forms. `"18.0"^^xsd:decimal` and `"18"^^xsd:integer` would differ.
- **Reason:** comparisons in rules mean what they say about the values the interpretation gives. Motivated by [[constraints#XSD datatypes]] and [[decisions#Exact XSD values with proven canonical forms]].

### Comparison facts precomputed outside Elpi

`Guard.render` renders `valueCompare(<op>, <arg>, <arg>)`, with variables as `?name` and literals in N-Triples syntax. `guardGoal` turns it into a lookup in a table `rdf.cmp-<op>` that the bridge fills for the pairs of literals of the input. Rule heads reuse body terms, so the literals of a closure are those of the input. The table is built only when a rule with a comparison guard is in the rule list. After `shrink-trusted-base` (V2), `toDatalog` exports `valueCompare op` as a binary predicate `valueCompare_<op>/2` with the same facts.

- **Alternative rejected:** implement value comparison in Elpi. `cmp_term` does not order rationals or dates.
- **Reason:** the facts are untrusted, and the checker re-decides every guard. Motivated by [[constraints#cmp_term orders only numbers and strings]] and [[decisions#Elpi finds, Lean checks]].

## Constraints

- XSD 1.1 Part 2 §3.3.3 and §3.3.7 ([[constraints#XSD datatypes]]) bind `xsd-values#Semantic value order` (must).
- lean-elpi's `cmp_term` ([[constraints#cmp_term orders only numbers and strings]]) binds the decision *Comparison facts precomputed outside Elpi* (must).

## Risks / Trade-offs

- **Comparison facts are quadratic in the literals of the input.** → They are generated only when a rule with a comparison guard is in the rule list, and only for pairs of the same kind.
- **`DateTime.compare?_spec` needs the XSD 1.1 partial order transcribed.** → It is integer arithmetic over `daysFromCivil` and the ±14:00 window; if the indeterminate case proves too costly, `dateTime` comparisons are left out of `Guard.Holds` for this change and recorded.
- **Not kernel-safe.** `valueCompare` uses `Rat` and string parsing. → It stays on `native_decide` paths until `shrink-trusted-base` shows it reduces.
