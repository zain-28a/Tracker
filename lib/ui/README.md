# ui

The shared widgets every screen is built from. Usage: `docs/contracts.md`, sections 3 to 5.

- `glass/`: liquid glass for floating chrome (bars, sheets, toasts), in three quality tiers.
- `depth/`: the lit, non-glass surfaces: tiles, wells, the bento grid and the paint helpers.
- `controls/`: buttons, inputs, rows, the undo toast. Its import includes `depth/`.
- `sheets/`: the one sheet system.
- `navigation/`: the one page route, with the back gesture.
- `charts/`: charts, the day strip and rolling figures.

`depth/` stands alone; the others build on it. Sheets and toasts do not import `glass/`: the app root
hands it to them through `FloatingSurfaceScope`. The wheels' lens is the one control made of glass. Nothing here holds strings or imports a feature.
