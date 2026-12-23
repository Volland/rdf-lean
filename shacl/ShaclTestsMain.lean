import ShaclTests

-- @tg: implements:: [[openspec:shacl12-core#SHACL 1.2 test suite]]
-- @tg: verifies:: [[openspec:shacl12-conditional#Conditional validation theorems#Old schemas are unchanged]] {level: e2e}
-- @tg: verifies:: [[openspec:shacl-core#SHACL W3C conformance#Core tests]] {level: e2e}
-- @tg: verifies:: [[openspec:shacl12-core#SHACL 1.2 test suite#Supported tests pass]] {level: e2e}
/-- Run the W3C SHACL Core tests, 1.0 and 1.2; fail on a failing test that is not skipped, or a
skipped test that passes. -/
def main : IO UInt32 := do
  let mut code : UInt32 := 0
  for suite in [LeanRDF.Shacl.W3C.core, LeanRDF.Shacl.W3C.core12] do
    let (passed, skipped, problems) ← LeanRDF.Shacl.W3C.run suite
    IO.println s!"W3C SHACL {suite.name}: {passed} passed, {skipped} skipped"
    unless problems.isEmpty do
      IO.eprintln s!"{problems.length} W3C SHACL {suite.name} problem(s):\n{"\n".intercalate problems}"
      code := 1
  return code
