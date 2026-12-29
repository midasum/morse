<!-- maia:workflow -->
## Workflow

The work is in `.maia/kanban/`, one card for each goal.
`current.md` is the card in work.

1. Write in the card what changes, why, and for whom:
   one need, in 60 words at most.
2. Write the fixture: scenarios in the words of the audience.
3. Write the plan in the card's WIP page, the file of
   `.maia/kanban/wip/` that the card names after `wip:`.
   Its steps are boxes under `## Plan`. Then the technical
   approach, the refused alternatives, the decisions.
4. Bind the scenarios in the steps file.
5. Build until the scenarios and the checks pass.

Agree on 1 to 3 with the owner before 4 and 5.

At the end, move the card to `done/`. Its WIP page stays.
<!-- /maia:workflow -->
