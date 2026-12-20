# Embervale multiplayer beta

Every seat competes for its own victory. Friends can pick the same realm and still face each other with separate armies and private sight. NPCs compete independently too.

## Play with friends
Use the [web game](https://appfr3d.github.io/embervale/). Each player needs a separate browser window in the foreground and a network that supports WebRTC. If a stale game is open, refresh before joining.

1. Tap **Multiplayer → Host**. Enter a player name and a distinctive room name. Leave the password blank to let anyone with the name join, or set a unique game password. Never reuse an account password.
2. Choose two to five human players including the host. Add up to three NPCs within the five-seat limit. Four or five seats need at least an 80×80 map. The host chooses map, size, seed, victory rules and NPC difficulty. Every human chooses a realm on the Host or Join form. Duplicate realms are welcome. Seats use blue, red, violet, green and gold in join order. NPCs take the last seats. The same colours appear on clothing, health bars and the minimap. Custom maps currently support solo playtests only.
3. Create the room and tap **Copy invite**. Share the link with friends and send any password separately. Opening the link fills in the room name. Players can also tap **Multiplayer → Join** and type it. Room names ignore case and repeated spaces. Player names must be different.
4. The host taps **Start match** when everyone has joined. Destroy every rival Hall to win. In **Crown** rooms, breaching the Bastion and holding the Crown at home for five minutes also wins. Everyone shares the Crown marker and day cycle. Each realm keeps private fog and sees only the fighters in sight. NPCs can attack any other player or each other. You can see who controls each realm by tapping **Live**. Time continues at 1× through menus and building placement.
5. A guest leaving before launch frees the seat. Using Leave during play concedes the realm. Everyone gets the final map when the match ends.

## Returning to a match

If a call interrupts play, bring the same tab back to the foreground. A working connection catches up automatically. If disconnected, tap the countdown or refresh the same tab, then tap **Return to** followed by the room name. Wait for synchronization before giving orders. A locked room recognizes your tab without asking for the password again. A new tab, the invitation and the password alone cannot recover the seat.

The host counts down 30 game seconds from the last acknowledgment. The guest estimate uses local time and can differ. Reconnect before the host countdown expires or your realm concedes. If the old connection still appears active, retry after three seconds. Keep the tab open and allow session storage.

**Host departure** ends the session. The host must keep playing or watching even after losing a Hall. No account, public directory, late joins, migration, pause or online saves. Solo saves are separate. If joining times out, check the name and the host’s network, keep the game open and try another Wi-Fi network. A network that blocks WebRTC may require a dedicated relay. Use this beta for friendly games.

## Network and privacy
PeerJS 1.5.5 is bundled locally under MIT (web/PEERJS-LICENSE.txt). Its public signaling service looks up the SHA-256-derived room ID. The game does not send the literal room name, game password or password response to the directory. A guessed name can be hashed, so a name alone is not a secret. Standard PeerJS ICE servers assist with NAT traversal. Direct connections can reveal network addresses to peers. Signaling and relay providers see network metadata. Use trusted opponents.

The invitation contains a room name in the fragment, never a password. A locked host derives an HMAC key with PBKDF2-SHA256, a fresh room salt and 210,000 iterations. A joining guest proves knowledge of the password with a fresh single-use challenge over an encrypted WebRTC data channel. This is a casual access check. A malicious host could attempt offline guesses. No identity verification, dedicated authoritative server or anti-cheat is provided. A modified client can inspect hidden simulation state and a modified host can alter orders.

## Implementation
The web export adds a native HTML dialog for touch keyboards and password fields. web/rooms.js handles room discovery, setup and ordered reliable channels. The host associates commands with a channel's seat, limits each batch and gives every client the same command sequence. The export embeds a digest of the Godot pack and room transport code in the handshake. A mismatched client must refresh.

sim/online.gd creates the existing Godot match and validates command packets before invoking the same economy, production, movement and combat methods as solo. Each browser renders its own realm. The host publishes a frame every two 20 Hz ticks. Guests advance only through received frames. Each eighth game second a state hash checks for divergence. Order gaps, excessive backlog and hash errors stop a guest. The full world runs locally, so fog is a presentation rule. Fallen realms stop working while the remaining realms continue. Production packaging is still static GitHub Pages. No room data is written to GitHub.


At launch each guest receives a random 128-bit seat secret over the data channel. It lives in tab session storage until leaving or finishing, or until that session is discarded. Protect the tab and its storage. A fresh challenge authenticates a return. An active channel blocks replacement, and a replaced channel loses all authority. The host remembers accepted sequence numbers and journals orders and periodic hashes in memory. The guest reconstructs the original seat from the seed in bounded windows and checks hashes before issuing new orders. An order that never reached the host is not retried. Long matches require more replay time and host memory.

### Wall orders

A wall packet carries the first tile in x and y. The auxiliary array holds 1–31 further points as row × map width + column. A single tile repeats its start. Each simulation validates the indices and expands the same grid path, with a maximum of 128 distinct tiles. The host and peers recheck the ordering seat’s builders, sight, terrain and payment before creating sites. The checksum includes pending wall queues.
