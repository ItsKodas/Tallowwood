class_name TimberLook
extends RefCounted

# What timber buildings are made of: rough boards across, each leaning out over the one below, log posts, and paler boards inside.

const BOARDS := [Color("c39c78"), Color("b58f70"), Color("cda987"), Color("ab9280")]
# The dark under each board, and behind them.
const LIP := Color("5f4236")
const LOG := Color("a5765a")
# Round windows and doors, paler so they show in the shade.
const FRAME := Color("b9a48f")
# How high each board is, and how far out from the middle of the wall it is at its top and its bottom.
const BOARD := 0.31
const TOP_OUT := 0.06
const LOW_OUT := 0.105
