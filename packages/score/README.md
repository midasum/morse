# score

A score for learning games, from the experiments of Numinum.

- A good answer raises a bar by 1, or by the `worth` that you give for a harder one. A mistake lowers it by 1.
- The bar goes down slowly with time, so a good rhythm counts.
- The score is the highest point of the bar: a mistake never takes it down.
- The scale is a logarithm: the first answers count most, and `target` gives 1000 points.

It has no dependency, no clock and no state: each function takes the time in ms
and answers a new value.

```js
import * as Score from "score";

const rules = { ...Score.easy, target: 10 };
let game = Score.start(now);
game = Score.succeeds(game, rules, now);
game = Score.fails(game, rules, now);

Score.bar(game, rules, now); // the bar now, 1 at the target
Score.best(game, rules); // its highest point
Score.points(Score.best(game, rules)); // the score, 1000 at the target
Score.left(game, rules, now); // the time left, from 1 to 0
```

| Rules | `target` | `decay`, per second | `length`, in ms |
| --- | --- | --- | --- |
| `easy` | 24 | 0.036 | 60000 |
| `medium` | 12 | 0.018 | 90000 |
| `hard` | 8 | 0.012 | 120000 |
| `elite` | 6 | 0.009 | 150000 |

Choose `target` as the height of the bar that a good player reaches. With one
good answer each `s` seconds, the bar goes toward `1 / (1 - exp(-decay * s))`.

Before a first release: choose a name, remove `private`, and publish with the
compiled `Score.res.mjs`.
