class_name StoneLook
extends RefCounted

# What stone buildings are made of: rows of stones in all sizes, some further out than others, in greys and tans warm enough that
# the screen's few colours never turn them pink or green.

const STONES := [Color("b8a48c"), Color("a59380"), Color("c6b092"), Color("968779")]
const GAP := Color("6f6054")
const CAP := Color("c7b69c")
const ROW := 0.27
const LOW_OUT := 0.085
const HIGH_OUT := 0.13
