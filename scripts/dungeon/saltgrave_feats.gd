class_name SaltgraveFeats
extends RefCounted
## Saltgrave Barrow's feats: id -> [name, how to do it]. Plain data in its own file, so cosmetics
## and unit tests can read it without loading the dungeon.

const FEATS := {
	&"shipshape": ["Shipshape", "Kill Brannoc before any Wreckage pile floats away"],
	&"seers_path": ["Seer's Path", "Finish the Stonecircle without a wrong stone"],
	&"starved": ["Starved", "Morrigh's Devours only ever eat builders or fillers"],
	&"unbroken_hunt": ["Unbroken Hunt", "Never set down or lose the Hunt Rune before phase 3"],
	&"restless_no_more": ["Restless No More", "Groups only (no Barrow Skeleton rises)"],
	&"grounded": ["Grounded", "No Stormbrand hits you while Soaked"],
	&"written_in_time": ["Written in Time", "Carve Hrafnkel's whole name within 30s of phase 3"],
	&"low_tide": ["Low Tide", "Full clear in under 20 minutes with no deaths"],
}
