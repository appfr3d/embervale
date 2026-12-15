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
