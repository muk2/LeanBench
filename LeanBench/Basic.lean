/-
  LeanBench.Basic - Core types for the benchmarking framework
-/

/-- Configuration for a benchmark run. -/
structure BenchConfig where
  /-- Number of warm-up iterations before measurement. -/
  warmupIterations : Nat := 10
  /-- Minimum number of measured iterations. -/
  minIterations : Nat := 100
  /-- Maximum wall-clock time for a single benchmark (seconds). -/
  maxTime : Float := 5.0
  deriving Repr, Inhabited

/-- Result of a single benchmark. -/
structure BenchResult where
  /-- Human-readable name of the benchmark. -/
  name : String
  /-- Number of measured iterations actually performed. -/
  iterations : Nat
  /-- Arithmetic mean of per-iteration time in nanoseconds. -/
  meanNs : Float
  /-- Standard deviation of per-iteration time in nanoseconds. -/
  stddevNs : Float
  /-- Minimum observed time in nanoseconds. -/
  minNs : Float
  /-- Maximum observed time in nanoseconds. -/
  maxNs : Float
  /-- Median time in nanoseconds. -/
  medianNs : Float
  /-- 5th percentile in nanoseconds. -/
  p5Ns : Float
  /-- 95th percentile in nanoseconds. -/
  p95Ns : Float
  deriving Repr, Inhabited

/-- A group of benchmark results (e.g., for comparison). -/
structure BenchGroup where
  /-- Name of the group. -/
  name : String
  /-- Individual results within the group. -/
  results : Array BenchResult
  deriving Repr, Inhabited
