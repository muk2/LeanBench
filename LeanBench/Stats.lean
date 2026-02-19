/-
  LeanBench.Stats - Statistical analysis of timing samples
-/
namespace LeanBench.Stats

/-- Compute the arithmetic mean of an array of floats. -/
def mean (xs : Array Float) : Float :=
  if xs.size == 0 then 0.0
  else
    let sum := xs.foldl (· + ·) 0.0
    sum / xs.size.toFloat

/-- Compute the variance (population) of an array of floats. -/
def variance (xs : Array Float) : Float :=
  if xs.size == 0 then 0.0
  else
    let m := mean xs
    let sumSq := xs.foldl (fun acc x => acc + (x - m) * (x - m)) 0.0
    sumSq / xs.size.toFloat

/-- Compute the standard deviation (population) of an array of floats. -/
def stddev (xs : Array Float) : Float :=
  Float.sqrt (variance xs)

/-- Return the minimum value in a non-empty array, or 0.0 for empty. -/
def min (xs : Array Float) : Float :=
  if xs.size == 0 then 0.0
  else xs.foldl Min.min xs[0]!

/-- Return the maximum value in a non-empty array, or 0.0 for empty. -/
def max (xs : Array Float) : Float :=
  if xs.size == 0 then 0.0
  else xs.foldl Max.max xs[0]!

/-- Sort an array of floats in ascending order. -/
def sortAsc (xs : Array Float) : Array Float :=
  xs.qsort (· < ·)

/-- Compute a given percentile (0.0 .. 1.0) using linear interpolation.
    Assumes a *sorted* input array. -/
def percentileSorted (sorted : Array Float) (p : Float) : Float :=
  if sorted.size == 0 then 0.0
  else if sorted.size == 1 then sorted[0]!
  else
    let idx := p * (sorted.size - 1).toFloat
    let lo := idx.toUInt64.toNat   -- floor index
    let hi := Nat.min (lo + 1) (sorted.size - 1)
    let frac := idx - lo.toFloat
    sorted[lo]! * (1.0 - frac) + sorted[hi]! * frac

/-- Compute the median. -/
def median (xs : Array Float) : Float :=
  percentileSorted (sortAsc xs) 0.5

/-- Compute the p-th percentile (0 .. 100). -/
def percentile (xs : Array Float) (p : Float) : Float :=
  percentileSorted (sortAsc xs) (p / 100.0)

end LeanBench.Stats
