/-
  LeanBench.Examples - Example benchmarks demonstrating the framework
-/
import LeanBench.Basic
import LeanBench.Combinators

namespace LeanBench.Examples

/-- Generate a list of Nats [0, 1, ..., n-1]. -/
def mkList (n : Nat) : List Nat :=
  (List.range n)

/-- Generate an array of Nats #[0, 1, ..., n-1]. -/
def mkArray (n : Nat) : Array Nat :=
  (Array.range n)

-- ---------------------------------------------------------------
-- List vs Array: map
-- ---------------------------------------------------------------

def listMapBench (cfg : BenchConfig := {}) : IO BenchResult :=
  let data := mkList 10000
  LeanBench.bench "List.map (+1) 10k" (fun () => data.map (· + 1)) cfg

def arrayMapBench (cfg : BenchConfig := {}) : IO BenchResult :=
  let data := mkArray 10000
  LeanBench.bench "Array.map (+1) 10k" (fun () => data.map (· + 1)) cfg

def mapGroup (cfg : BenchConfig := {}) : IO BenchGroup :=
  LeanBench.group "List.map vs Array.map" #[
    listMapBench cfg,
    arrayMapBench cfg
  ]

-- ---------------------------------------------------------------
-- Sorting
-- ---------------------------------------------------------------

/-- Insert into a sorted list (helper for insertion sort). -/
def insInto [Ord α] (x : α) : List α → List α
  | [] => [x]
  | y :: ys =>
    match Ord.compare x y with
    | .lt | .eq => x :: y :: ys
    | .gt => y :: insInto x ys

/-- A simple insertion sort for comparison. -/
def insertionSort [Ord α] (xs : List α) : List α :=
  xs.foldl (fun acc x => insInto x acc) []

def sortGroup (cfg : BenchConfig := {}) : IO BenchGroup :=
  -- Use a small list so insertion sort doesn't take forever
  let data := (mkList 500).reverse   -- worst-case for insertion sort
  LeanBench.group "Sorting algorithms (n=500)" #[
    LeanBench.bench "List.mergeSort" (fun () => data.mergeSort (· ≤ ·)) cfg,
    LeanBench.bench "insertionSort"  (fun () => insertionSort data) cfg
  ]

-- ---------------------------------------------------------------
-- String operations
-- ---------------------------------------------------------------

def stringConcatLoop (n : Nat) : String := Id.run do
  let mut s := ""
  for _ in [:n] do
    s := s ++ "a"
  return s

def stringConcatInterp (n : Nat) : String := Id.run do
  let mut s := ""
  for _ in [:n] do
    s := s!"{s}a"
  return s

def stringGroup (cfg : BenchConfig := {}) : IO BenchGroup :=
  LeanBench.group "String concatenation (n=200)" #[
    LeanBench.bench "String.append loop" (fun () => stringConcatLoop 200) cfg,
    LeanBench.bench "s! interpolation"   (fun () => stringConcatInterp 200) cfg
  ]

-- ---------------------------------------------------------------
-- List vs Array: foldl
-- ---------------------------------------------------------------

def foldGroup (cfg : BenchConfig := {}) : IO BenchGroup :=
  let listData := mkList 10000
  let arrData  := mkArray 10000
  LeanBench.group "List.foldl vs Array.foldl (sum 10k)" #[
    LeanBench.bench "List.foldl" (fun () => listData.foldl (· + ·) 0) cfg,
    LeanBench.bench "Array.foldl" (fun () => arrData.foldl (· + ·) 0) cfg
  ]

/-- Run all example benchmarks. -/
def runExamples : IO Unit := do
  let cfg : BenchConfig := { warmupIterations := 5, minIterations := 50, maxTime := 1.0 }
  LeanBench.runAll #[
    mapGroup cfg,
    sortGroup cfg,
    stringGroup cfg,
    foldGroup cfg
  ]

end LeanBench.Examples
