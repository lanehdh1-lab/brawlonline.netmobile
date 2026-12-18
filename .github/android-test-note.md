Download logs (Settings > Help) saves the zip to the phone's Downloads/Brawl Online folder and opens Android's share menu, so it can go straight to Discord or email. It used to save inside Android/data, which file apps can't open since Android 11. EmissaryRecomp branch android-download-logs (aa2bcb5d).
To try: Settings > Help > Download logs. The share menu should open, and the message should say Downloads/Brawl Online/brawl-online-logs-<date>.zip. Check that the file is in My Files > Downloads > Brawl Online.

Also in this build (EmissaryRecomp android-test-combined de4be3c = android-download-logs + android-latency; launcher KittenBrix android-latency):
- On-screen stick: each touch reaches the game as the screen reads it, not held to the next display frame. To try: play with touch controls; dashes and stick flicks should feel a little snappier.
- The game stays on the network it started on (Wi-Fi stays Wi-Fi if Android wants to switch to mobile data), and every network change is written to Download logs as emissary-recomp/Logs/network.txt. To try: play a few games, then Download logs and look for network.txt.
- Less background work while a game runs (fewer is-the-game-running checks), and big downloads and file writes no longer freeze the launcher page. To try: install Project Punch (Settings > Add-ons); the launcher should stay responsive while it downloads.
