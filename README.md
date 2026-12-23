![](../../workflows/gds/badge.svg) ![](../../workflows/docs/badge.svg) ![](../../workflows/test/badge.svg) ![](../../workflows/fpga/badge.svg)

# Bouncing name

Your name flies around a VGA monitor and changes color at every wall. When it hits a corner exactly, the whole screen lights up.

![The name THOMAS bouncing around a black screen](docs/demo.gif)

This is a [Tiny Tapeout](https://tinytapeout.com) design: a few hundred logic gates that can be loaded onto an FPGA today, or made into a real chip. There is no processor and no software in it.

## Put your name in it

1. Press **Use this template** at the top of this page, then **Create a new repository**. Keep it public.
2. In your new repo, open [src/project.v](src/project.v), press the pencil, and change the name near the top:

   ```verilog
   localparam NAME = "THOMAS";
   ```

   Up to 12 characters: A-Z, 0-9, spaces and `-` `'` `.` `!`
3. Press **Commit changes**. GitHub now builds your chip and your FPGA file. This takes about 10 minutes, and you can watch it in the **Actions** tab.
4. Open [flash.mcdonaghcorp.com](https://flash.mcdonaghcorp.com), paste the link of your repo, and load it onto a Tiny Tapeout FPGA board.

If something goes wrong with your name, the Actions tab says what to change.

## What you need

- A Tiny Tapeout FPGA board
- A [Tiny VGA Pmod](https://github.com/mole99/tiny-vga) in the board's output Pmod connector, and a VGA monitor

| Switches 1 and 2 | Speed |
|---|---|
| off, off | slow |
| on, off | faster |
| off, on | fast |
| on, on | fastest |

The 7-segment display flickers while this runs. It shares its pins with the VGA Pmod.

## How it works

A monitor draws its picture one dot at a time, left to right and top to bottom, 60 times a second. The design keeps up with it: for every dot, 25 million times a second, it works out whether that dot is part of your name.

- [src/project.v](src/project.v) has your name, the bouncing and the drawing. Start here.
- [src/letter.v](src/letter.v) has the shape of every letter, drawn with 1s and 0s.
- [src/hvsync_generator.v](src/hvsync_generator.v) counts along with the monitor.

Your name isn't stored in a memory. The tools turn the letters you used into logic gates and leave the others out, so your name decides how the chip is wired.

## Now try changing...

From easy to hard. The checks on GitHub don't mind any of these.

1. **The colors.** Each one is two bits of red, green and blue near the top of `project.v`. What does `6'b11_10_01` look like?
2. **A letter.** Redraw one in `letter.v`, or turn the `!` into a heart and put it after your name.
3. **The background.** It is `BLACK` until you hit a corner. Look for `GRAY` and make it something else.
4. **A pause switch.** `ui_in[2]` is switch 3, and it does nothing yet. Make the name stop while it is on.
5. **Rainbow letters.** `which_letter` counts the letters from left to right. Can every letter have its own color?

## Make it a real chip

A design on an FPGA is gone when you load the next one. To have your name in silicon for good, submit it to a Tiny Tapeout shuttle:

1. Give your design its own name. It has to start with `tt_um_`, and has to be the same in two places: `top_module` in [info.yaml](info.yaml) and the `module` line in [src/project.v](src/project.v). For example `tt_um_yourgithubname_bouncing_name`.
2. Put your own title, author and description in [info.yaml](info.yaml), and describe what you changed in [docs/info.md](docs/info.md).
3. For a 3D view of your chip, turn on GitHub Pages: **Settings**, **Pages**, and choose **GitHub Actions** as the source. Until you do, the last step of the gds action (`viewer`) fails. The FPGA flasher doesn't mind that.
4. Check that the gds, docs and test actions are green, then submit your repo at [app.tinytapeout.com](https://app.tinytapeout.com). Submitting costs money.

An FPGA starts with everything at zero and a chip starts out random, so keep resetting every register you add.

## Testing on your own computer

With Icarus Verilog and Python installed:

```
cd test
pip install -r requirements.txt
make          # what GitHub runs
make strict   # also checks that it bounces exactly as designed
```

`make strict` stops passing once you change how the design looks or moves. That's fine.

## AI Usage

This project uses AI heavily. Thomas McDonagh came up with the idea, chose what it should do and approved the design. Claude (Opus 5.6) wrote the Verilog, the tests and the documentation, apart from the parts listed under Credits.

## Credits

- The letters come from [font8x8](https://github.com/dhepper/font8x8) by Daniel Hepper, based on IBM's VGA fonts (public domain).
- `hvsync_generator.v` comes from the [Tiny Tapeout VGA Playground](https://github.com/TinyTapeout/vga-playground) (Apache 2.0), unchanged.
- The project layout is Tiny Tapeout's [Verilog template](https://github.com/TinyTapeout/ttsky-verilog-template) (Apache 2.0).

The rest was made for this project, as described under AI Usage. License: [Apache 2.0](LICENSE).
