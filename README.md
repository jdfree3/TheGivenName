# The Given Name

A fantasy CRPG for the Xteink X4 Pro, played as an illustrated book. The sea has been gone for eleven years. It did not dry up. It went to look for someone.

![Title page](docs/images/title-page-a-ship-aground.png)

**Status:** Stages 0 and 1 passed on the reader on 24 December 2026, and Stage 2, the first fights, on 25 December. Stage 3, a whole invented day, passed in Given Lab 0.3.9. Stage 4, the real first ninety minutes, is in The Given Name 0.6.0, in the bone look that Josh chose, with ten trades to choose from, each with something only it can do, and he is playing it. The rules of the later acts are being tried ahead of time in Given Lab 0.8.0, which is as big as the finished game will be: see [late rules](docs/late-rules.md). Stage 5, the rest of Act One, is being written since 27 December 2026. See the [build process](docs/build-process.md), the [milestones](docs/design.md#milestones), and the [checks](docs/checks.md) that every build goes through.

## Josh: what is safe to open

| Open | Leave shut |
| --- | --- |
| [Design](docs/design.md): how the game plays | The whole `sealed` folder |
| [World](docs/world.md): places, peoples and creatures | |
| [Build process](docs/build-process.md): what gets built, and what you test | |
| [Mockups](docs/mockups.md): every screen that gives nothing away | |
| [House style](docs/house-style.md): how the writing is done | |

The plot lives in `sealed`. File names in there give nothing away, GitHub does not show its contents in commits, and commit messages never say what happens. It stays shut until you have finished the game once or twice.

GitHub search can still find text inside `sealed`, so avoid searching this repository for a character's name.

## Layout

```
docs/      safe to read
sealed/    the plot, the script, late screens and the art sources
engine/    the code both apps share, and how scene files are written
apps/      lab is Given Lab, given is The Given Name, each with its package and preview
tests/     a pretend reader and the tests that run on it
tools/     packing, the scene checker, a check for leaks, and the art archive
assets/    icon sources
```

The build tools, the test harness and the device notes come from [XteinkStuff](https://github.com/jdfree3/XteinkStuff).
