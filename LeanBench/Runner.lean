/-
  LeanBench.Runner - Benchmark execution engine
-/
import LeanBench.Basic
import LeanBench.Timer
import LeanBench.Stats

namespace LeanBench.Runner

open LeanBench.Timer LeanBench.Stats

/-- Run warm-up iterations for a pure function, discarding results. -/
def warmupPure (f : Unit → α) (n : Nat) : IO Unit := do
  for _ in [:n] do
    let _ ← timePure f
  return ()

/-- Run warm-up iterations for an IO action. -/
def warmupIO (act : IO α) (n : Nat) : IO Unit := do
  for _ in [:n] do
    let _ ← timeIO_ act
  return ()

/-- Collect timing samples for a pure function.
    Runs at least `cfg.minIterations` iterations, and keeps going
    until `cfg.maxTime` seconds have elapsed (checked every iteration). -/
def collectPure (f : Unit → α) (cfg : BenchConfig) : IO (Array Float) := do
  let mut samples : Array Float := #[]
  let startWall ← getNanos
  let maxNs := (cfg.maxTime * 1.0e9).toUInt64.toNat
  -- Phase 1: run minIterations unconditionally
  for _ in [:cfg.minIterations] do
    let ns ← timePure f
    samples := samples.push ns.toFloat
  -- Phase 2: keep running until wall-clock budget is exhausted
  -- Use a bounded loop to avoid infinite iteration
  let maxExtra := cfg.minIterations * 100  -- upper bound on extra iters
  for _ in [:maxExtra] do
    let now ← getNanos
    if now - startWall >= maxNs then
      break
    let ns ← timePure f
    samples := samples.push ns.toFloat
  return samples

/-- Collect timing samples for an IO action. -/
def collectIO (act : IO α) (cfg : BenchConfig) : IO (Array Float) := do
  let mut samples : Array Float := #[]
  let startWall ← getNanos
  let maxNs := (cfg.maxTime * 1.0e9).toUInt64.toNat
  for _ in [:cfg.minIterations] do
    let ns ← timeIO_ act
    samples := samples.push ns.toFloat
  let maxExtra := cfg.minIterations * 100
  for _ in [:maxExtra] do
    let now ← getNanos
    if now - startWall >= maxNs then
      break
    let ns ← timeIO_ act
    samples := samples.push ns.toFloat
  return samples

/-- Build a `BenchResult` from raw nanosecond samples. -/
def buildResult (name : String) (samples : Array Float) : BenchResult :=
  let sorted := Stats.sortAsc samples
  { name       := name
    iterations := samples.size
    meanNs     := Stats.mean samples
    stddevNs   := Stats.stddev samples
    minNs      := Stats.min samples
    maxNs      := Stats.max samples
    medianNs   := Stats.median samples
    p5Ns       := Stats.percentileSorted sorted 0.05
    p95Ns      := Stats.percentileSorted sorted 0.95 }

/-- Run a benchmark of a pure function (full pipeline: warm-up, collect, analyse). -/
def runPure (name : String) (f : Unit → α) (cfg : BenchConfig := {}) : IO BenchResult := do
  IO.println s!"  benchmarking {name} ..."
  warmupPure f cfg.warmupIterations
  let samples ← collectPure f cfg
  let r := buildResult name samples
  return r

/-- Run a benchmark of an IO action. -/
def runIO (name : String) (act : IO α) (cfg : BenchConfig := {}) : IO BenchResult := do
  IO.println s!"  benchmarking {name} ..."
  warmupIO act cfg.warmupIterations
  let samples ← collectIO act cfg
  let r := buildResult name samples
  return r

end LeanBench.Runner
