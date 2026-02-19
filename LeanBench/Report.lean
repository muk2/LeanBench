/-
  LeanBench.Report - Pretty-printing of benchmark results
-/
import LeanBench.Basic

namespace LeanBench.Report

/-- Format nanoseconds into a human-readable string with appropriate units. -/
def formatNs (ns : Float) : String :=
  if ns < 1000.0 then
    s!"{ns.toString} ns"
  else if ns < 1_000_000.0 then
    let us := ns / 1000.0
    s!"{us.toString} \u00B5s"   -- micro-sign
  else if ns < 1_000_000_000.0 then
    let ms := ns / 1_000_000.0
    s!"{ms.toString} ms"
  else
    let s := ns / 1_000_000_000.0
    s!"{s.toString} s"

/-- Right-pad a string to the given width. -/
def padRight (s : String) (w : Nat) : String :=
  if s.length >= w then s
  else s ++ String.ofList (List.replicate (w - s.length) ' ')

/-- Left-pad a string to the given width. -/
def padLeft (s : String) (w : Nat) : String :=
  if s.length >= w then s
  else String.ofList (List.replicate (w - s.length) ' ') ++ s

/-- Print a single benchmark result in a compact one-line summary. -/
def printResult (r : BenchResult) : IO Unit := do
  IO.println s!"  {padRight r.name 30} mean {padLeft (formatNs r.meanNs) 14}   \u00B1 {padLeft (formatNs r.stddevNs) 14}   ({r.iterations} iters)"

/-- Print a divider line. -/
def printDivider : IO Unit :=
  IO.println (String.ofList (List.replicate 90 '-'))

/-- Print a header for a benchmark group. -/
def printGroupHeader (name : String) : IO Unit := do
  IO.println ""
  printDivider
  IO.println s!"  {name}"
  printDivider

/-- Print a full benchmark group with header and results. -/
def printGroup (g : BenchGroup) : IO Unit := do
  printGroupHeader g.name
  for r in g.results do
    printResult r
  -- If more than one result, show relative comparison
  if g.results.size > 1 then
    if let some baseline := g.results[0]? then
      IO.println ""
      IO.println "  Relative to first:"
      for r in g.results do
        let ratio := r.meanNs / baseline.meanNs
        let pct := (ratio - 1.0) * 100.0
        let sign := if pct >= 0.0 then "+" else ""
        IO.println s!"    {padRight r.name 28} {padLeft (s!"{ratio.toString}x") 10}  ({sign}{pct.toString}%)"

/-- Print a detailed single-result report with percentiles. -/
def printDetailed (r : BenchResult) : IO Unit := do
  IO.println s!"  Benchmark: {r.name}"
  IO.println s!"    Iterations : {r.iterations}"
  IO.println s!"    Mean       : {formatNs r.meanNs}"
  IO.println s!"    Std Dev    : {formatNs r.stddevNs}"
  IO.println s!"    Min        : {formatNs r.minNs}"
  IO.println s!"    Max        : {formatNs r.maxNs}"
  IO.println s!"    Median     : {formatNs r.medianNs}"
  IO.println s!"    P5         : {formatNs r.p5Ns}"
  IO.println s!"    P95        : {formatNs r.p95Ns}"

end LeanBench.Report
