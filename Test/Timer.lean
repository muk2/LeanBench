/-
  Test.Timer — Sanity tests for LeanBench timing and runner infrastructure
-/
import LeanBench

open LeanBench LeanBench.Report

/-- Helper: assert a boolean condition. -/
def assertTrue (label : String) (cond : Bool) : IO Unit := do
  if !cond then
    throw <| IO.userError s!"FAIL {label}: expected true"

/-- Helper: assert two floats are within tolerance. -/
def assertApprox (label : String) (actual expected : Float) (tol : Float := 0.001) : IO Unit := do
  if (actual - expected).abs > tol then
    throw <| IO.userError s!"FAIL {label}: expected {expected}, got {actual}"

def testNoOpIsFast : IO Unit := do
  IO.println "  Testing no-op benchmark is fast..."
  let r ← bench "no-op" (fun () => ()) { warmupIterations := 3, minIterations := 50, maxTime := 1.0 }
  -- A no-op should complete in under 1ms mean
  assertTrue "no-op mean < 1ms" (r.meanNs < 1_000_000.0)
  assertTrue "no-op min ≥ 0" (r.minNs ≥ 0.0)
  IO.println s!"  no-op: OK (mean {formatNs r.meanNs})"

@[noinline] def doSum (n : Nat) : IO Nat := do
  let mut s := 0
  for i in [:n] do
    s := s + i
  pure s

def testMoreWorkTakesMoreTime : IO Unit := do
  IO.println "  Testing more work → more time..."
  let cfg : BenchConfig := { warmupIterations := 5, minIterations := 50, maxTime := 2.0 }
  let small ← benchIO "sum 100" (doSum 100) cfg
  let big ← benchIO "sum 100000" (doSum 100000) cfg
  IO.println s!"  small={formatNs small.meanNs}, big={formatNs big.meanNs}"
  assertTrue "big.meanNs > small.meanNs" (big.meanNs > small.meanNs)
  IO.println s!"  proportionality: OK"

def testMinIterationsRespected : IO Unit := do
  IO.println "  Testing minIterations is respected..."
  let cfg : BenchConfig := { warmupIterations := 2, minIterations := 75, maxTime := 10.0 }
  let r ← bench "range 1000" (fun () => List.range 1000) cfg
  assertTrue "iterations ≥ 75" (r.iterations ≥ 75)
  IO.println s!"  minIterations: OK ({r.iterations} iterations ≥ 75)"

def testStddevNonNegative : IO Unit := do
  IO.println "  Testing stddev is non-negative..."
  let cfg : BenchConfig := { warmupIterations := 3, minIterations := 30, maxTime := 1.0 }
  let r ← bench "array map" (fun () => (Array.range 1000).map (· + 1)) cfg
  assertTrue "stddev ≥ 0" (r.stddevNs ≥ 0.0)
  assertTrue "mean > 0" (r.meanNs > 0.0)
  assertTrue "min ≤ mean" (r.minNs ≤ r.meanNs)
  assertTrue "mean ≤ max" (r.meanNs ≤ r.maxNs)
  assertTrue "p5 ≤ median" (r.p5Ns ≤ r.medianNs)
  assertTrue "median ≤ p95" (r.medianNs ≤ r.p95Ns)
  IO.println s!"  statistical invariants: OK"

def testBenchIO : IO Unit := do
  IO.println "  Testing benchIO..."
  let cfg : BenchConfig := { warmupIterations := 3, minIterations := 20, maxTime := 1.0 }
  let r ← benchIO "IO.pure" (pure 42 : IO Nat) cfg
  assertTrue "IO bench iterations ≥ 20" (r.iterations ≥ 20)
  assertTrue "IO bench mean > 0" (r.meanNs > 0.0)
  IO.println s!"  benchIO: OK ({r.iterations} iters, mean {formatNs r.meanNs})"

def testGroupComparison : IO Unit := do
  IO.println "  Testing group comparison..."
  let cfg : BenchConfig := { warmupIterations := 3, minIterations := 30, maxTime := 1.0 }
  let g ← group "test group" #[
    bench "fast" (fun () => (Array.range 100).map (· + 1)) cfg,
    bench "slow" (fun () => (List.range 5000).map (· + 1)) cfg
  ]
  assertTrue "group has 2 results" (g.results.size == 2)
  assertTrue "group name" (g.name == "test group")
  assertTrue "slow > fast" (g.results[1]!.meanNs > g.results[0]!.meanNs)
  IO.println s!"  group: OK"

def testFormatNs : IO Unit := do
  IO.println "  Testing formatNs..."
  -- Just verify it doesn't crash on various magnitudes
  let _ := formatNs 50.0          -- ns
  let _ := formatNs 5000.0        -- µs
  let _ := formatNs 5_000_000.0   -- ms
  let _ := formatNs 5_000_000_000.0 -- s
  let _ := formatNs 0.0           -- edge: zero
  IO.println "  formatNs: OK"

def testDetailedReport : IO Unit := do
  IO.println "  Testing printDetailed..."
  let cfg : BenchConfig := { warmupIterations := 3, minIterations := 20, maxTime := 1.0 }
  let r ← bench "detailed test" (fun () => (Array.range 500).foldl (· + ·) 0) cfg
  printDetailed r
  IO.println "  printDetailed: OK"

def main : IO Unit := do
  IO.println "=== LeanBench Timer/Runner Tests ==="
  testNoOpIsFast
  testMoreWorkTakesMoreTime
  testMinIterationsRespected
  testStddevNonNegative
  testBenchIO
  testGroupComparison
  testFormatNs
  testDetailedReport
  IO.println "=== All Timer/Runner tests passed ==="
