# Fan progression · V146

- Weapon levels 10, 30, 60, 100 and 150 grant 1, 2, 4, 4 and 4 specialization points respectively. Cumulative total 1, 3, 7, 11, 15. Points are derived from the saved weapon level and the occupied rows of all skills. One row costs one point, at most five per fully ranked skill. Picking the opposite side swaps in place. Removing a choice frees the point for another skill. No automatic assignment on level-up.
- Old free choices are retained in skill then row order up to the earned budget, only on fully ranked skills. This never spends ordinary Mastery points.
- Three linked Extra Blade nodes require 10, 20, 40 points invested before the purchase, respectively. Each costs one Mastery point. Existing legacy ranks are converted to legal nodes and excess points become available again. Three base blades, three via Mastery, two via Rare fan. The prologue still shows twelve.
- Fan level contribution starts at two and gains eight over the next twenty levels instead of adding ten from zero. Both curves cap at ten. Starter weapon hits for 10 instead of 8.
- The QA-only portal uses the same tree. Check tree_test.gd, fan_anchor_test.gd and lab_test.gd in an isolated profile. Run field.gd with --fixed-fps 60 and STYLE=Melee or STYLE=Ranged in a clean profile only. It simulates the opening group with scripted movement and writes local test progress.
