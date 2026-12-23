## Why

The built-in search of `add-elpi-rule-search` knows nothing of a user's domain. Someone who knows that approvals come from the project lead can write a much shorter search. Since `checkQuery` decides, such a program needs no trust in its answers, only limits on what it can do while it runs.

It is a change of its own because its review is about confinement, not about logic.

## What Changes

- **User finders:** `--finder file.elpi` runs the user's own search program first. It gets no access to files, processes or the network, and its answers pass the same checker.
- `leanrdf-rules prove` takes `--finder` and `--timeout`.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `rule-search`: user finders, their confinement and the two options.

## Impact

**Depends on:** `add-elpi-rule-search`.

**Code:** `elpi/LeanRDFElpi/Finder.lean` (new), `elpi/RulesMain.lean`.

**tg.md sections touched:** [[decisions#User finders run without effects]], [[decisions#Elpi finds, Lean checks]], [[changes#add-user-finders]].
