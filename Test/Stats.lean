/-
  Test.Stats — Unit tests for LeanBench.Stats
-/
import LeanBench.Stats

open LeanBench.Stats

/-- Helper: assert two floats are within tolerance. -/
def assertApprox (label : String) (actual expected : Float) (tol : Float := 0.001) : IO Unit := do
  if (actual - expected).abs > tol then
    throw <| IO.userError s!"FAIL {label}: expected {expected}, got {actual}"

/-- Helper: assert a boolean condition. -/
def assertTrue (label : String) (cond : Bool) : IO Unit := do
  if !cond then
    throw <| IO.userError s!"FAIL {label}: expected true"

def testMean : IO Unit := do
  IO.println "  Testing mean..."
  assertApprox "mean [1..5]" (mean #[1.0, 2.0, 3.0, 4.0, 5.0]) 3.0
  assertApprox "mean singleton" (mean #[42.0]) 42.0
  assertApprox "mean identical" (mean #[7.0, 7.0, 7.0]) 7.0
  assertApprox "mean empty" (mean #[]) 0.0
  assertApprox "mean two" (mean #[10.0, 20.0]) 15.0
  assertApprox "mean negative" (mean #[-3.0, 3.0]) 0.0
  IO.println "  mean: OK"

def testVariance : IO Unit := do
  IO.println "  Testing variance..."
  assertApprox "variance constant" (variance #[5.0, 5.0, 5.0, 5.0]) 0.0
  assertApprox "variance empty" (variance #[]) 0.0
  assertApprox "variance singleton" (variance #[10.0]) 0.0
  -- variance of [1,2,3,4,5]: mean=3, sumSq=10, var=10/5=2.0
  assertApprox "variance [1..5]" (variance #[1.0, 2.0, 3.0, 4.0, 5.0]) 2.0
  -- variance of [-1,1]: mean=0, sumSq=2, var=2/2=1.0
  assertApprox "variance symmetric" (variance #[-1.0, 1.0]) 1.0
  IO.println "  variance: OK"

def testStddev : IO Unit := do
  IO.println "  Testing stddev..."
  assertApprox "stddev constant" (stddev #[5.0, 5.0, 5.0]) 0.0
  assertApprox "stddev empty" (stddev #[]) 0.0
  -- stddev of [1..5] = sqrt(2) ≈ 1.4142
  assertApprox "stddev [1..5]" (stddev #[1.0, 2.0, 3.0, 4.0, 5.0]) 1.4142 (tol := 0.01)
  -- stddev is always non-negative
  assertTrue "stddev non-negative" (stddev #[1.0, 100.0, 3.0, 50.0] ≥ 0.0)
  IO.println "  stddev: OK"

def testMinMax : IO Unit := do
  IO.println "  Testing min/max..."
  assertApprox "min [3,1,4,1,5]" (LeanBench.Stats.min #[3.0, 1.0, 4.0, 1.0, 5.0]) 1.0
  assertApprox "max [3,1,4,1,5]" (LeanBench.Stats.max #[3.0, 1.0, 4.0, 1.0, 5.0]) 5.0
  assertApprox "min singleton" (LeanBench.Stats.min #[42.0]) 42.0
  assertApprox "max singleton" (LeanBench.Stats.max #[42.0]) 42.0
  assertApprox "min empty" (LeanBench.Stats.min #[]) 0.0
  assertApprox "max empty" (LeanBench.Stats.max #[]) 0.0
  assertApprox "min negative" (LeanBench.Stats.min #[-5.0, -1.0, -10.0]) (-10.0)
  assertApprox "max negative" (LeanBench.Stats.max #[-5.0, -1.0, -10.0]) (-1.0)
  IO.println "  min/max: OK"

def testSortAsc : IO Unit := do
  IO.println "  Testing sortAsc..."
  let sorted := sortAsc #[5.0, 3.0, 1.0, 4.0, 2.0]
  assertApprox "sortAsc[0]" sorted[0]! 1.0
  assertApprox "sortAsc[1]" sorted[1]! 2.0
  assertApprox "sortAsc[2]" sorted[2]! 3.0
  assertApprox "sortAsc[3]" sorted[3]! 4.0
  assertApprox "sortAsc[4]" sorted[4]! 5.0
  -- already sorted
  let sorted2 := sortAsc #[1.0, 2.0, 3.0]
  assertApprox "sortAsc already sorted" sorted2[1]! 2.0
  -- empty
  assertTrue "sortAsc empty" ((sortAsc #[]).size == 0)
  IO.println "  sortAsc: OK"

def testMedian : IO Unit := do
  IO.println "  Testing median..."
  -- odd count
  assertApprox "median odd [3,1,2]" (median #[3.0, 1.0, 2.0]) 2.0
  -- even count: median of [1,2,3,4] = interpolation at idx 1.5 = 2.5
  assertApprox "median even [1,2,3,4]" (median #[1.0, 2.0, 3.0, 4.0]) 2.5
  -- singleton
  assertApprox "median singleton" (median #[99.0]) 99.0
  -- two elements
  assertApprox "median two" (median #[10.0, 20.0]) 15.0
  -- unsorted input
  assertApprox "median unsorted" (median #[50.0, 10.0, 30.0, 20.0, 40.0]) 30.0
  IO.println "  median: OK"

def testPercentile : IO Unit := do
  IO.println "  Testing percentile..."
  let sorted := sortAsc #[10.0, 20.0, 30.0, 40.0, 50.0]
  -- p=0.0 → first element
  assertApprox "p0" (percentileSorted sorted 0.0) 10.0
  -- p=1.0 → last element
  assertApprox "p100" (percentileSorted sorted 1.0) 50.0
  -- p=0.5 → median = 30.0
  assertApprox "p50" (percentileSorted sorted 0.5) 30.0
  -- p=0.25 → idx 1.0 → 20.0
  assertApprox "p25" (percentileSorted sorted 0.25) 20.0
  -- singleton
  assertApprox "p50 singleton" (percentileSorted #[7.0] 0.5) 7.0
  -- empty
  assertApprox "p50 empty" (percentileSorted #[] 0.5) 0.0
  -- percentile (0..100 scale)
  assertApprox "percentile 50" (percentile #[10.0, 20.0, 30.0, 40.0, 50.0] 50.0) 30.0
  IO.println "  percentile: OK"

def main : IO Unit := do
  IO.println "=== LeanBench Stats Tests ==="
  testMean
  testVariance
  testStddev
  testMinMax
  testSortAsc
  testMedian
  testPercentile
  IO.println "=== All Stats tests passed ==="
