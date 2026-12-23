## Why

LeanRDF has a logic programming engine, and rules are logic programs, but the two do not meet: the Elpi tools take only the regimes' rules, and domain rules are searched by `leanrdf-decide`, which saturates everything before it looks at the query. Two things follow.

- A question about one contractor derives the consequences for all of them.
- When the answer is "not derived", nothing says what was missing. A blocked agent needs "Dave needs an NDA with status Active", not "no".

Both are what goal-directed logic programming is for. Elpi stays untrusted: it proposes a certificate or a set of missing facts, and `checkQuery` decides.

## What Changes

- Domain rules (`--axioms`, `.n3` or `.srl`) become Elpi clauses beside the regime's rules.
- **Goal-directed search:** only the facts a query demands are derived; the answers are those of the full closure.
- **Missing facts (abduction):** for a query that is not derived, sets of facts over predicates the user allows that would make it derivable, each with a checked certificate for the data plus those facts.
- **User finders:** `--finder file.elpi` runs the user's own search program first. It gets no access to files, processes or the network, and its answers pass the same checker.
- A command line, `leanrdf-rules prove`, in the Elpi package.

## Capabilities

### New Capabilities

- `rule-search`: Elpi search for domain rules: clauses, goal-directed search, missing facts, user finders and the command line.

### Modified Capabilities

None. `elpi-bridge` generates clauses from any `Rule`; its requirements hold unchanged.

## Impact

**Depends on:** `add-domain-rules` (archived). Reads `.srl` once `add-sparql-rl-rules` is applied.

**Code:** `elpi/LeanRDFElpi/Demand.lean`, `Abduce.lean`, `Finder.lean`, `Rules.lean`, `elpi/RulesMain.lean` (new); `Codegen.lean`, `Saturate.lean`, `elpi/saturate.elpi`.

**Requirements:** builds on [[openspec:elpi-bridge#Rule clauses]], [[openspec:elpi-bridge#Saturation]] and [[openspec:domain-rules#Checking under domain rules]].

**tg.md sections touched:** [[decisions#Elpi finds, Lean checks]], [[decisions#Domain rules are trusted axioms]], [[decisions#Release the checkers, not the Elpi tools]], [[changes#add-elpi-rule-search]].
