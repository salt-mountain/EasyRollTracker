std = "lua51"
exclude_files = { "EasyRollTracker/Libs" }
ignore = {
	"11.", -- shortcut: undefined globals are hidden, enable once we have a list of the target client's API
	"212", -- unused arguments, common in WoW event handlers
	"6..", -- whitespace and line length
}
