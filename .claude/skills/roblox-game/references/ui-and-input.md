# UI and input

More than half of the players hold a phone. Build for the small screen first, then use the space on a computer.

## The screen is already partly taken

| Zone | Taken by |
|---|---|
| Top left | Roblox menu, chat button and the open chat window |
| Top strip | Roblox's top bar; ask `GuiService.TopbarInset` what is free |
| Bottom left (touch) | Thumbstick |
| Bottom right (touch) | Jump button |
| Edges | Notches and rounded corners: `ScreenGui.ScreenInsets = CoreUISafeInsets` |

- Free for our things on a phone: the strip beside the chat button, the middle of the edges, a few slots at the bottom in the middle.
- Look at every new window with the chat **open**, on a 667 x 375 phone, in landscape.
- Let the player fold the menus away with a small arrow right beside them. A game that is hidden under its own menus was our worst phone review.
- New players see only what they can use now. Each button appears when its moment comes (`shared/Reveal.luau`).

## Building it

- Position and size in scale, with `UISizeConstraint`, `UIAspectRatioConstraint` and layout objects for the limits. Text needs
  `TextScaled` with a `UITextSizeConstraint`, or it becomes unreadable on a phone. Nothing important below 14 px.
- Touch targets at least 44 x 44 px, with space between them.
- `Activated` for every button: it works with mouse, touch and gamepad. `MouseButton1Click` does not cover them all.
- One `make/panel/button/label` module for the whole game. Colours and sizes live there, so all windows match.
- Every list window has five states: normal, empty, loading, error, locked. The empty one tells what to do.
- One window open at a time. Opening one closes the other; Escape, B on the gamepad and an X all close it.
- A closing animation that ends late can hide a window that was opened again. Give each opening a number and compare it at the end.
- A picture of a 3D item is a `ViewportFrame` built once. Don't rebuild it on every change of coins.
- The game halts when a window with dozens of 3D pictures opens → all are built in one frame → build cards from a queue, about 4 ms
  per frame from the top, and take the old pictures over when the list changes, so they don't blink (70 pictures: 70 ms → 26 ms).
- Don't rebuild a long list behind a running show: 80 pet pictures halt it for a moment. Mark the list as old and rebuild it when the show is over.
- Signs in the world (`BillboardGui`) need `MaxDistance` and a size in studs, or prices from the next zone fill the screen.
- Text on a `SurfaceGui` is read from one side only. Check it from where the players stand.
- Emojis differ on every device and vanish on a light background. Draw the icons that matter.
- Give the label the room its longest text needs: translations are a third longer, late-game numbers are "999.9T".

## A look of its own

Flat coloured boxes read as a prototype. One material from the game's world (our cabin: planks, snow, painted boards) on everything makes it
a brand.

- Draw three directions as still pictures and let the owner choose, before touching code.
- Pictures hold only **light and shadow** (white and black, half transparent); the colour is the frame's `BackgroundColor3`. One button
  picture then serves every colour, and the game can be read before the pictures load.
- All small pictures on one sheet, cut with `ImageRectOffset` and `ImageRectSize`: one upload, one request. `ScaleType.Slice` works on a cut;
  a negative width in `ImageRectSize` mirrors it. `ScaleType.Tile` needs a picture of its own.
- Draw at 2x and store the scale beside the rectangle. A script that draws the sheet and writes the Luau table of rectangles keeps both
  in step.
- Decorations go in a `Folder` inside the frame: `UIListLayout` skips what is in it, but `AutomaticSize` still **counts** it. Take the height
  from `UIListLayout.AbsoluteContentSize` divided by the `UIScale`.
- A `ScrollingFrame` cuts the outlines of its rows: give it 2 px of `UIPadding` and an inset for the scroll bar.
- One rule for text: dark ink on light paper, light text with a dark outline on everything else. Let `label()` choose by its parent.
- Seasonal decorations are a layer with one switch, so the event ends without touching a window.
- Decoration must not take room on a phone: drop the ropes and the snow there first.

## Input

- Ask `UserInputService.PreferredInput` for what the player uses **now**, and listen for its change. `TouchEnabled` is also true on a laptop
  with a touch screen.
- New actions go through the Input Action System (`InputContext`, `InputAction`, `InputBinding`); `ContextActionService` is being
  replaced. Its on/off property is set by the owner in the Properties window.
- An open window switches the game input off, or the click that buys also digs.
- Hints show the right key for each device: "E", a button picture, "Tap".
- Keys that Roblox or players already use: Tab, /, `, 0-9, Shift, Escape.
- Holding is easier than fast clicking. For a low-effort game holding (or a switch) is the main input.
- A fight in third person on a phone (robot game, 2026-12): one thumb walks, the other one fights, none is left for the camera → it follows the enemy, and a finger that moves on a fight button turns it. The camera looks past the
  shoulder, so "up" slips past a close enemy → turn the walking straight at it.
- `Player.DevTouchCameraMode` can be written only on the server; the default "Follow" turns the camera with every step to the side → `Classic`. `Path2D.Transparency` can't be written by a game → dim its colour (2026-12).

## A button or prompt that does nothing

Check in this order: does the handler run at all (print)? Is something invisible lying over the button (`Active`, `ZIndex`, a
full-screen frame)? Do two modules set the same `Visible` or `Enabled`? Does the server refuse without saying so (always return a
message)? Does the called function do **all** of it? Our "Open the shop" prompt did nothing because `show("Items")` only picked
the page and nobody made the window visible. One `open(page)` that does everything prevents that.
