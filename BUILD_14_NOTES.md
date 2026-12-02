# Build 14 test checklist

1. Queue two CM responses less than two seconds apart from one ship. The second should be rejected during planning.
2. Queue CM orders until ammunition would be overcommitted. The excess order should be rejected.
3. Force an AI CM attempt while Chanson is cooling. Chanson should retry after cooldown rather than permanently abandoning the salvo.
4. Observe an enemy salvo outside 120 hexes. It should not be drawn or listed until a friendly ship detects it.
5. Zoom in during close combat:
   - ships should become larger vector silhouettes;
   - missile salvos should appear as oriented arrowheads;
   - beams should flash cyan;
   - ECM should pulse violet rings;
   - PD should emit gold tracer bursts.
6. Confirm missile weapon hits remove a specific tube in the status panel.
