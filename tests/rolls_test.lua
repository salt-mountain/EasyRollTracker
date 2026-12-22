-- Run from the repository root: lua5.1 tests/rolls_test.lua
dofile("EasyRollTracker/rolls.lua")
local ext = eRollTracker.ext

local session
local function new() session = ext.NewRollSession(100) end
local function roll(name, value, max) return ext.AddRoll(session, name, value, max or 100) end
local function pass(name) return ext.AddPass(session, name) end

-- Standings as "name:tier:status ..." in display order.
local function expect(want, tied)
	local standings = ext.GetStandings(session)
	local got = {}
	for _, p in ipairs(standings.players) do
		table.insert(got, p.name .. ":" .. p.tier .. ":" .. (p.status or "-"))
	end
	got = table.concat(got, " ")
	assert(got == want, "\nwant " .. want .. "\ngot  " .. got)
	got = table.concat(standings.tied, " ")
	assert(got == (tied or ""), "\nwant tied " .. (tied or "") .. "\ngot  " .. got)
end

-- One player's events as "kind ..." in the order they happened.
local function kinds(name, want)
	for _, p in ipairs(ext.GetStandings(session).players) do
		if p.name == name then
			local got = {}
			for _, item in ipairs(p.events) do
				table.insert(got, item.kind .. (item.round or ""))
			end
			got = table.concat(got, " ")
			assert(got == want, name .. "\nwant " .. want .. "\ngot  " .. got)
			return
		end
	end
	error("no player " .. name)
end

-- empty session
new()
expect("")

-- ranking: main over off, lower maximums not separated, extra rolls, arrival order
new()
roll("A", 98, 99)
roll("B", 2)
roll("C", 40, 50)
roll("D", 40, 99)
roll("B", 100)
expect("B:main:leader A:off:- C:off:- D:off:-")
kinds("B", "first extra")

-- equal players below first place keep arrival order
new()
roll("A", 50)
roll("B", 50)
roll("C", 90)
roll("A", 99)
expect("C:main:leader A:main:- B:main:-")
kinds("A", "first extra")

-- simple tie
new()
roll("A", 90)
roll("B", 90)
expect("A:main:waiting B:main:waiting", "A B")
roll("A", 10)
expect("A:main:tied B:main:waiting", "A B")
roll("B", 20)
expect("B:main:leader A:main:-")
kinds("B", "first tiebreak1")

-- repeated ties
new()
roll("A", 90)
roll("B", 90)
roll("A", 50)
roll("B", 50)
expect("A:main:waiting B:main:waiting", "A B")
roll("B", 7)
roll("A", 8)
expect("A:main:leader B:main:-")
kinds("A", "first tiebreak1 tiebreak2")

-- three-way tie where one drops out; settled order follows how far each got
new()
roll("A", 90)
roll("B", 90)
roll("C", 90)
roll("D", 90)
roll("A", 5)
roll("B", 60)
roll("C", 60)
roll("D", 30)
expect("B:main:waiting C:main:waiting D:main:- A:main:-", "B C")
roll("A", 100)
kinds("A", "first tiebreak1 extra")
roll("B", 1)
roll("C", 2)
expect("C:main:leader B:main:- D:main:- A:main:-")

-- one tied player rolls twice before the other rolls
new()
roll("A", 90)
roll("B", 90)
roll("A", 10)
roll("A", 100)
roll("B", 20)
expect("B:main:leader A:main:-")
kinds("A", "first tiebreak1 extra")

-- another maximum is not a tie-break, and off spec ties use each player's own
new()
roll("A", 40, 99)
roll("B", 40, 50)
roll("A", 30)
roll("B", 30, 99)
expect("A:off:waiting B:off:waiting", "A B")
roll("A", 3, 99)
roll("B", 4, 50)
expect("B:off:leader A:off:-")
kinds("A", "first extra tiebreak1")

-- late higher first roll during a tie
new()
roll("A", 90)
roll("B", 90)
roll("A", 10)
roll("C", 95)
-- unfinished tie: whoever still had to roll is listed first
expect("C:main:leader B:main:- A:main:-")
roll("B", 99)
kinds("B", "first extra")

-- late higher first roll after a tie is settled; ignoring and restoring the leader
new()
roll("A", 90)
roll("B", 90)
roll("A", 10)
roll("B", 20)
local late = roll("C", 95)
expect("C:main:leader B:main:- A:main:-")
late.ignored = true
expect("B:main:leader A:main:- C:none:-")
kinds("C", "ignored")
late.ignored = nil
expect("C:main:leader B:main:- A:main:-")

-- late equal first roll after a tie was settled owes every round
new()
roll("A", 90)
roll("B", 90)
roll("A", 50)
roll("B", 50)
roll("A", 9)
roll("B", 8)
roll("C", 90)
expect("A:main:tied B:main:tied C:main:waiting", "A B C")
roll("C", 50)
expect("A:main:tied B:main:tied C:main:waiting", "A B C")
roll("C", 100)
expect("C:main:leader A:main:- B:main:-")

-- ignoring and restoring the first roll
new()
local first = roll("A", 90)
roll("B", 80)
roll("A", 20)
first.ignored = true
expect("B:main:leader A:main:-")
kinds("A", "ignored first")
first.ignored = false
expect("A:main:leader B:main:-")
kinds("A", "first extra")

-- ignoring and restoring a tie-break roll
new()
roll("A", 90)
roll("B", 90)
local tiebreak = roll("A", 80)
roll("B", 20)
expect("A:main:leader B:main:-")
tiebreak.ignored = true
expect("A:main:waiting B:main:tied", "A B")
roll("A", 10)
expect("B:main:leader A:main:-")
tiebreak.ignored = nil
expect("A:main:leader B:main:-")
kinds("A", "first tiebreak1 extra")

-- mistaken /roll 99 followed by /roll 100
new()
local mistake = roll("A", 70, 99)
roll("A", 60)
expect("A:off:leader")
mistake.ignored = true
expect("A:main:leader")
kinds("A", "ignored first")

-- off spec wins when the only main spec player passes; undoing the pass
new()
roll("A", 10)
roll("B", 80, 99)
local passed = pass("A")
expect("B:off:leader A:none:passed")
kinds("A", "withdrawn pass")
passed.ignored = true
expect("A:main:leader B:off:-")
kinds("A", "first ignored")

-- a pass withdraws tie-breaks and extras, and the tie ends
new()
roll("A", 90)
roll("B", 90)
roll("A", 10)
roll("A", 11)
pass("A")
expect("B:main:leader A:none:passed")
kinds("A", "withdrawn withdrawn withdrawn pass")

-- pass without rolling
new()
pass("A")
roll("B", 1, 99)
expect("B:off:leader A:none:passed")

-- pass and then roll off spec; arrival is that of the new roll
new()
roll("A", 90)
pass("A")
roll("B", 50, 99)
roll("A", 50, 99)
expect("B:off:waiting A:off:waiting", "B A")
kinds("A", "withdrawn pass first")

-- invalid maximums never count
new()
roll("A", 500, 1000)
expect("A:none:-")
pass("A")
roll("A", 101, 101)
expect("A:none:passed")
roll("A", 1)
roll("A", 101, 101)
expect("A:main:leader")
kinds("A", "invalid pass invalid first invalid")

-- off-spec-only tie
new()
roll("A", 50, 99)
roll("B", 50, 99)
roll("A", 2, 99)
roll("B", 3, 99)
expect("B:off:leader A:off:-")

-- the main spec maximum comes from the session
session = ext.NewRollSession(50)
roll("A", 40, 100)
roll("B", 30, 50)
expect("B:main:leader A:none:-")

-- the winner of a settled tie stays ahead of the loser when overtaken
new()
roll("A", 87)
roll("B", 87)
roll("A", 31)
roll("B", 42)
expect("B:main:leader A:main:-")
roll("C", 95)
expect("C:main:leader B:main:- A:main:-")
pass("C")
expect("B:main:leader A:main:- C:none:passed")

-- passing gives no second chance in the same tier
new()
roll("A", 5)
roll("B", 50)
pass("A")
roll("A", 99)
expect("B:main:leader A:none:passed")
kinds("A", "withdrawn pass extra")
roll("A", 80, 99)
expect("B:main:leader A:off:-")

-- passing before rolling costs nothing
new()
pass("A")
roll("A", 99)
expect("A:main:leader")

-- an ignored roll does not use up the tier
new()
roll("A", 5).ignored = true
pass("A")
roll("A", 99)
expect("A:main:leader")

print("rolls_test: OK")
