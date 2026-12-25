# The Given Name

A fantasy CRPG for the Xteink X4 Pro, played as an illustrated book. The sea has been gone for eleven years. It did not dry up. It went to look for someone.

![Title page](docs/images/title-page-a-ship-aground.png)

**Status:** design finished, nothing built yet. The next step is Stage 0 in the [build process](docs/build-process.md).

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
tools/     a check for leaks, run before every commit, and the art archive
apps/      the two apps, from Stage 0 onward
```

The build tools, the test harness and the device notes come from [XteinkStuff](https://github.com/jdfree3/XteinkStuff).
