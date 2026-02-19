/-
  LeanBench.Combinators - Convenient combinators for defining benchmarks
-/
import LeanBench.Basic
import LeanBench.Runner
import LeanBench.Report

namespace LeanBench

open LeanBench.Runner LeanBench.Report

/-- Benchmark a pure function and return its result. -/
def bench (name : String) (f : Unit → α) (cfg : BenchConfig := {}) : IO BenchResult :=
  runPure name f cfg

/-- Benchmark an IO action and return its result. -/
def benchIO (name : String) (act : IO α) (cfg : BenchConfig := {}) : IO BenchResult :=
  runIO name act cfg

/-- Run a group of benchmarks, printing results and comparisons. -/
def group (name : String) (benchmarks : Array (IO BenchResult)) : IO BenchGroup := do
  printGroupHeader name
  let mut results : Array BenchResult := #[]
  for b in benchmarks do
    let r ← b
    printResult r
    results := results.push r
  let g : BenchGroup := { name := name, results := results }
  -- Print comparison if more than one
  if g.results.size > 1 then
    if let some baseline := g.results[0]? then
      IO.println ""
      IO.println "  Relative to first:"
      for r in g.results do
        let ratio := r.meanNs / baseline.meanNs
        let pct := (ratio - 1.0) * 100.0
        let sign := if pct >= 0.0 then "+" else ""
        IO.println s!"    {padRight r.name 28} {padLeft (s!"{ratio.toString}x") 10}  ({sign}{pct.toString}%)"
  return g

/-- Compare two pure functions head-to-head. -/
def compare (groupName : String)
    (name1 : String) (f1 : Unit → α)
    (name2 : String) (f2 : Unit → β)
    (cfg : BenchConfig := {}) : IO BenchGroup := do
  LeanBench.group groupName #[
    bench name1 f1 cfg,
    bench name2 f2 cfg
  ]

/-- Run all benchmark groups and print a summary. -/
def runAll (groups : Array (IO BenchGroup)) : IO Unit := do
  IO.println "=============================================="
  IO.println "  LeanBench - Lean 4 Benchmarking Framework"
  IO.println "=============================================="
  let mut allGroups : Array BenchGroup := #[]
  for g in groups do
    let r ← g
    allGroups := allGroups.push r
  IO.println ""
  printDivider
  IO.println s!"  All benchmarks complete. ({allGroups.size} groups)"
  printDivider

end LeanBench
