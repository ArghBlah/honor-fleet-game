# Build 17 test checklist

1. Complete one committed cycle and confirm **Review last cycle** becomes enabled.
2. Enter replay and confirm the banner says `AUTHORITATIVE STATE LOCKED`.
3. Scrub from T+0 to T+10 and verify ship and missile positions change.
4. Use Previous/Next Event and confirm the displayed latest event changes.
5. Test Play/Pause at 0.25x and 4x.
6. Confirm planning controls, Queue Salvo, Queue CMs, Resume, and Commit cannot be used in replay.
7. Exit at T+3 and confirm the live game returns to the authoritative end-of-cycle positions, not T+3.
8. Re-enter replay, alter zoom/pan, exit, and confirm combat state is unchanged.
9. Commit a second cycle and confirm Review last cycle opens the newest sealed cycle.
