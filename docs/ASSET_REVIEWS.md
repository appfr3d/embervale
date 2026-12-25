# Independent building reviews

Each row records a separate fresh reviewer for the skirmish set. Use [the role brief](../agents/asset-reviewer.md) for future work. The verdict column summarizes the findings before adjustment. Recreate the comparison views after import with `xvfb-run -a godot --audio-driver Dummy -s tests/art_review.gd` or run with a real display. Images are in build/ at 1280 × 720, 2× zoom. The comparison fixture sets completed buildings directly for visual testing only.

| Type | Assessment | Change and follow-up |
| --- | --- | --- |
| Barracks | Revise | Crossed blades read well. The original door was about half a steward high. Increased width from 110 to 124 with aspect preserved and warmed the art. Barracks.png retains a smaller silhouette than the hall. The low doorway still needs a painted lintel and banner adjustment. |
| Range | Pass with staging issue | Roof and target read clearly. Moved the comparison worker away from the ridge. Range.png confirms the boots are clear. Real movement can still overlap roofs. |
| Stable | Revise | Horses and bays fit the projection. Increased width from 106 to 116. Stable.png shows more space per horse while keeping the stable below hall scale. |
| Forge | Pass with polish | Retained 105 width, warmed blue tones and extended the ground shadow down-right. Forge.png keeps the bright fire as focal point. Outline weight still varies with zoom. |
| Watchtower | Revise | Increased width from 72 to 90, preserving proportions. Watchtower.png and Occupied.png show the same tower with and without an archer. The occupied sprite is small at phone size, so the selection panel also names the occupant. |
| Wall | Revise | Raised logs from 23 to 30–31 and main posts from 30 to 38. Added split tips, grain, faction bands and short connected shadows. Wall.png shows a run, elbow and separate piece. Recheck junctions when adding gates. |
| Gate | Revise | A fresh reviewer measured the initial rise of 26 px over 86 px against the 48 px grid target, and noted a crest collision and hidden scaffold post. Aligned both feet to the wall, raised the lintel and moved scaffold posts inward. Gate.png, QuarterGate.png, HalfGate.png, OpenGate.png, LeftGate.png, LeftOpenGate.png and GateSite.png now show seated posts, head clearance and visible bracing. |

Each building uses its own full construction art with a separate progress strip. WallSite.png and GateSite.png use short timber works and a diagonal brace respectively. The other seven sites use unique sprites. Check the occupied passage in motion using the capture described in CINEMA.md. The two doors rotate in map space while the frame remains fixed. Test both diagonals after changing camera elevation.

## Starting Hearth Hall variants
The fresh Hall reviewer used the 1180×760 normal-zoom captures from scripts/realm_review.py. Verdict **Revise**. Both new variants read well at about 4.5 steward heights wide. The banners left only 25–30 screen pixels above the landing. The offline packer now raises the emblems by about 25 pixels, adds lintels and exposes the plank doors. Follow-up rowan-hall.png and saffron-hall.png show clearance near a standing steward's height. The corresponding 844×390 rowan-phone.png and saffron-phone.png retain distinct leaf and sun crests below the flags and HP bars. Stewards were beside the steps. The blocked Hall footprint prevents standing on the landing in play. Slate keeps its existing facade.

## Realm palisade replacement
A fresh wall reviewer returned **Revise**. The posts measured 92 px to a steward’s 70 px at 2×, with runs following the 64×36 grid step. Both gate directions fit and realm shields were distinct. The brace was hard to read, the rear rail clipped the shield and isolated walls needed a longer contact shadow. Raised the brace and its progress bar, shortened the rear rail to 84% and extended the isolated shadow along the sill. Checked the revised Wall, RowanWall, SaffronWall, Gate, LeftGate, EarlyWallSite, LateWallSite and LeftWallSite captures from tests/art_review.gd. A steward shares a post in the staged gate shot. Normal placement checks occupied cells.

## Crown Bastion
A fresh reviewer checked Bastion, Moon, Behind and Dawn from tests/bastion_review.gd. Verdict **Pass**. Purple banners, finial and portcullis separate the neutral objective from the Hall and tower. Its width is about six steward heights beside the Hall’s 4.5. The base follows the projection, the gate clears a steward, and selected units remain readable through the stone. The reviewer spotted a rear steward's torch floating above the roof at night. The revised Moon capture hides the flame. Behind keeps the selected unit and its ring visible through the faded keep.

## Stone wall upgrade

A fresh reviewer returned **Revise** for the first browser pass at 1280 × 720. The corner fit the diamond grid and posts stood around 1.3 steward heights. Flat panels, pale caps and thin exposed ends needed work. Added gilt seat shields, shaded coping edges, solid end faces and course highlights. Original procedural geometry and colors in ui/world.gd, no external art. The same independent reviewer returned **Pass** on the revised build/stone-normal.png and build/stone-detail.png. The gate and corner met at both scales and the selected steward stayed visible. These stills do not verify hit areas or construction. Recreate with scripts/stone_web.py after the suite and export. tests/art_review.gd also stages stone runs and both gate states.

## Bridges
Independent verdict **Revise** on the 844×390 Bridge0, Bridge1 and Bridge2 views. The reviewer found the bar obscured a pennant and trees concealed the far bank. Raised the bar by 26 logical pixels (39 screen pixels at 1.5×). Cleared the comparison banks and moved the selected steward onto the finished deck. Re-rendered with tests/art_review.gd at 844×390 and 1180×820. The follow-up build/Phone.png shows the selection ring, both landings and clearance above the near flag. The tablet captures build/Bridge0.png through Bridge2.png pair finished decks with 50%, 10% and 90% construction respectively.
