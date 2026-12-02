# Honor Fleet Build 15.1

Replace `scripts/playtest.gd` only.

## Linked launch quantity

When friendly ships are linked, the Launchers spinner now shows the combined missiles that all linked ships can actually launch at the selected time. Capacity accounts for:

- operational tubes;
- tube cooldown at the selected T+ time;
- existing tube reservations;
- remaining magazine ammunition;
- ammunition already reserved by queued orders.

The selected total is distributed round-robin across linked ships. Example: if Apollo has 14 available and Falcon has 8, selecting 22 queues Apollo 14 and Falcon 8. Selecting 10 queues 5 from each.

## Apollo diagnostics

The top status line now always displays both ships' current and maximum magazines. Every launch already logs its remaining magazine. If Apollo stops, the interface should now clearly distinguish ammunition exhaustion from unavailable/damaged/reserved tubes.
