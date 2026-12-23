## How it works

A name moves diagonally over a 640x480 VGA picture and turns round at the edges. Every edge gives it the next of six colors. When it hits a corner exactly, the background lights up for about a second.

There is no picture memory. For every pixel, the design works out whether that pixel is part of the name while the monitor is drawing it. The letters are constants, so only the letters in the name become logic.

## How to test

Give it a 25.175 MHz clock (25 MHz also works on most monitors), connect a VGA monitor and reset it. The name starts in the top left corner and moves down and to the right.

`ui[0]` and `ui[1]` set the speed, from 1 pixel per picture (both off) to 4 (both on).

## External hardware

- [Tiny VGA Pmod](https://github.com/mole99/tiny-vga) on the output pins
- VGA monitor
