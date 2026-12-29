# Fenestra

A terminal user-interface library in pure Ada 2022, modelled on Rust's
[ratatui](https://ratatui.rs). No C code, no ncurses: the terminal is driven
through termios and ioctl from the C library via `Interfaces.C` (Linux).

Immediate mode: each frame, widgets render into a `Buffer` of cells, and the
terminal writes only the cells that changed since the last frame.

| Package | What it does |
|---|---|
| `Fenestra` | colours (reset, indexed, RGB), styles and `Patch` |
| `Fenestra.Geometry` | rectangles; **SPARK, proved** |
| `Fenestra.Width` | a character's display width; **SPARK, proved** |
| `Fenestra.Width_Table` | generated from unicode-width 0.2.3 (`tools/width_table`) |
| `Fenestra.UTF8` | decoding (malformed bytes → U+FFFD) and encoding; **SPARK, proved** |
| `Fenestra.Texts` | `Span`, `Line`, `Text`, and word wrapping by display width |
| `Fenestra.Buffers` | the cell grid, wide and combining characters, the frame diff |
| `Fenestra.Layout` | splitting an area by `Length`, `Percentage`, `Min`, `Fill` |
| `Fenestra.Widgets` | `Block`, `Paragraph`, `Clear`, `List`, `Text_Input` |
| `Fenestra.Input` | escape sequences → key events (pure, tested headless); **SPARK, proved** |
| `Fenestra.Terminals` | raw mode, alternate screen, `Draw`, `Next_Event` |

Widths agree cell for cell with the `unicode-width` crate that ratatui uses,
so a screen laid out here matches one laid out by a ratatui program.

## Build, test, prove

```sh
alr build                       # library, tests and the example (or: gprbuild -P fenestra.gpr)
./bin/test_fenestra             # headless: renders compared as text, bytes as bytes
./bin/chat_demo                 # the example: a chat screen
gnatprove -P prove.gpr --level=2   # Geometry and Width: 53 checks
```

To regenerate the width table:

```sh
cargo run --release --manifest-path tools/width_table/Cargo.toml > src/fenestra-width_table.ads
```

## Example

`examples/chat_demo.adb`: a title bar, a scrolling conversation in a rounded
block, a one-line input box and a status line. Enter sends, Page Up/Down
scroll, Esc or Ctrl+C quits.

## Licence

MIT. See [LICENSE](LICENSE).
