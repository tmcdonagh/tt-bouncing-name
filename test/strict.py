# SPDX-License-Identifier: Apache-2.0
"""Checks this design exactly as it was written. Run with: make strict"""

import os
import re
from pathlib import Path

import cocotb

from check_name import read_name
from vga import HEIGHT, WIDTH, capture, start

GATES = os.environ.get("GATES") == "yes"  # the finished chip has no x or y to look into
SRC = Path(__file__).resolve().parent.parent / "src"
COLORS = [0b111100, 0b001100, 0b001111, 0b010111, 0b110011, 0b110100]
BLACK, FLASH = 0, 0b010101
NAME = read_name().upper()
NAME_WIDTH = 32 * len(NAME) - 4
X_MAX, Y_MAX = WIDTH - NAME_WIDTH, HEIGHT - 32


def letters():
    """The pictures in letter.v, as eight rows of eight dots each."""
    found = {" ": ["00000000"] * 8}
    for char, body in re.findall(r'"(.)":\s*drawing = \{(.*?)\};', (SRC / "letter.v").read_text(), re.S):
        found[char] = re.findall(r"8'b([01_]{8})", body)
    return found


def expected(x, y, color, background=BLACK):
    font = letters()
    picture = [[background] * WIDTH for _ in range(HEIGHT)]
    for n, char in enumerate(NAME):
        for row in range(32):
            for col in range(32):
                if font[char][row // 4][col // 4] == "1":
                    picture[y + row][x + 32 * n + col] = color
    return picture


async def place(dut, **values):
    """Changes registers between two pictures, and waits until the name has moved on from there."""
    for name, value in values.items():
        getattr(dut.user_project, name).value = value
    await capture(dut)  # everything moves right after this one


@cocotb.test()
@cocotb.parametrize(switches=[0, 3])
async def moves_diagonally(dut, switches):
    await start(dut, ui_in=switches)
    step = switches + 1
    # The first picture after reset is already one step along.
    for n in (1, 2, 3):
        frame = await capture(dut)
        where = n * step
        assert frame.pixels == expected(min(where, X_MAX), where, COLORS[0]), f"Picture {n} is wrong"


@cocotb.test(skip=GATES)
@cocotb.parametrize(
    (
        ("wall", "axis", "at", "forward"),
        [("right", "x", X_MAX - 1, 1), ("left", "x", 1, 0), ("bottom", "y", Y_MAX - 1, 1), ("top", "y", 1, 0)],
    )
)
async def bounces(dut, wall, axis, at, forward):
    await start(dut, ui_in=2)  # 3 pixels a picture, so it has to stop at the wall
    await capture(dut)
    going = {"x": "going_right", "y": "going_down"}[axis]
    other = {"x": "y", "y": "x"}[axis]
    middle = 100
    before = int(dut.user_project.color.value)
    await place(dut, **{axis: at, going: forward, other: middle, "going_right" if other == "x" else "going_down": 1})
    edge = {"right": X_MAX, "bottom": Y_MAX}.get(wall, 0)
    back = edge - 3 if edge else 3
    for n, at in enumerate((edge, back), 1):
        frame = await capture(dut)
        spot = {axis: at, other: middle + 3 * n}
        assert frame.pixels == expected(**spot, color=COLORS[(before + 1) % 6]), f"{wall} wall, picture {n}"
    assert int(dut.user_project.flash.value) == 0


@cocotb.test(skip=GATES)
async def uses_every_color(dut):
    await start(dut)
    await capture(dut)
    for n in range(6):
        await place(dut, x=1, going_right=0, y=50, going_down=1, color=n)
        frame = await capture(dut)
        assert frame.pixels == expected(0, 51, COLORS[(n + 1) % 6])


@cocotb.test(skip=GATES)
async def corner_flashes(dut):
    await start(dut)
    await capture(dut)
    await place(dut, x=X_MAX - 1, going_right=1, y=Y_MAX - 1, going_down=1, color=0)
    for n in range(2):
        frame = await capture(dut)
        assert frame.border == {0}
        assert frame.pixels == expected(X_MAX - n, Y_MAX - n, COLORS[1], FLASH)
    left = int(dut.user_project.flash.value)
    assert left == 62, "The flash should last 64 pictures"
    await place(dut, flash=1)
    frame = await capture(dut)
    assert frame.pixels == expected(X_MAX - 3, Y_MAX - 3, COLORS[1])


@cocotb.test(skip=GATES)
async def speed_can_change_at_a_wall(dut):
    await start(dut, ui_in=0)
    await capture(dut)
    dut.ui_in.value = 3
    await place(dut, x=X_MAX - 2, going_right=1, y=1, going_down=0, color=0)
    frame = await capture(dut)
    assert frame.pixels == expected(X_MAX, 0, COLORS[1], FLASH)
