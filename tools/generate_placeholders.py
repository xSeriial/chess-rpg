#!/usr/bin/env python3
"""Create missing placeholder art in assets/. Existing files are never touched.

Needs Pillow. Sizes and names are documented in assets/README.md.
"""

import os
import sys

from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.realpath(os.path.join(os.path.dirname(__file__), ".."))
FONT = os.path.join(ROOT, "assets", "fonts", "press_start_2p.ttf")
TILE = 16

INK = "#202038"
PAPER = "#f8f8f0"
GREY = "#585870"


def text(image, position, letters, color, size=8):
    draw = ImageDraw.Draw(image)
    draw.fontmode = "1"  # No smoothing, so every pixel has a palette colour.
    draw.text(position, letters, font=ImageFont.truetype(FONT, size), fill=color)


def new(width, height, color=(0, 0, 0, 0)):
    return Image.new("RGBA", (width, height), color)


def tile_sheet(*tiles):
    """One 16x16 tile per letter and colour, side by side."""
    image = new(len(tiles) * TILE, TILE)
    for index, (letter, color) in enumerate(tiles):
        image.paste(color, (index * TILE, 0, (index + 1) * TILE, TILE))
        text(image, (index * TILE + 4, 4), letter, INK)
    return image


def overworld_tiles():
    return tile_sheet(
        ("G", "#78c850"), ("P", "#e0c890"), ("W", "#5098e0"), ("T", "#308040"),
        ("H", "#c8a078"), ("R", "#d05848"), ("D", "#805030"), ("F", "#d8d0c0"),
    )


def indoor_tiles():
    return tile_sheet(
        ("F", "#d8d0c0"), ("R", "#d05848"), ("W", "#c8a078"), ("G", "#5098e0"),
        ("T", "#a87848"), ("S", "#805030"), ("B", "#8890d8"), ("P", "#308040"),
    )


def rookford_tiles():
    return tile_sheet(
        ("C", "#b8b0a8"), ("L", "#d8d0c8"), ("H", "#286038"), ("F", "#f0a0b8"),
        ("I", "#404858"), ("X", "#805030"), ("G", "#98c070"), ("O", "#5098e0"),
    )


def bay_tiles():
    return tile_sheet(
        ("B", "#c09060"), ("", "#f0e0a8"), ("P", "#38a068"), ("U", "#e86858"),
        ("K", "#906038"), ("X", "#d8c8a0"), ("G", "#c8d890"), ("S", "#3078c0"),
    )


def snow_tiles():
    return tile_sheet(
        ("P", "#a8b0c0"), ("", "#f0f4f8"), ("F", "#486878"), ("I", "#a8d8f0"),
        ("O", "#788090"), ("M", "#d0d8e8"), ("L", "#e8a838"), ("X", "#b8d0e0"),
    )


def cave_tiles():
    return tile_sheet(
        ("", "#887868"), ("P", "#80705f"), ("W", "#483c38"), ("R", "#605048"),
        ("K", "#70c0c8"), ("M", "#688858"), ("L", "#d8d0b0"), ("S", "#584840"),
    )


def arena_tiles():
    return tile_sheet(
        ("", "#e8d8b8"), ("", "#a87850"), ("W", "#706890"), ("B", "#c03848"),
        ("I", "#d8d0c8"), ("C", "#a83048"), ("T", "#e8c040"), ("R", "#585870"),
    )


def water():
    """4 frames side by side. Each is a block of 4x5 shapes, see assets/README.md."""
    image = new(4 * 4 * TILE, 5 * TILE, "#5098e0")
    draw = ImageDraw.Draw(image)
    sand = "#e0c890"
    for frame in range(4):
        for row in range(5):
            for column in range(4):
                x, y = (frame * 4 + column) * TILE, row * TILE
                draw.rectangle((x + 4 + 2 * frame, y + 7, x + 6 + 2 * frame, y + 8), fill=PAPER)
                if row == 4:  # A piece of land in one corner.
                    left, top = x + 13 * (column % 2), y + 13 * (column // 2)
                    draw.rectangle((left, top, left + 2, top + 2), fill=sand)
                    continue
                for shore, has_shore in (
                    ((x, y, x + 2, y + 15), column in (0, 3)),
                    ((x + 13, y, x + 15, y + 15), column in (2, 3)),
                    ((x, y, x + 15, y + 2), row in (0, 3)),
                    ((x, y + 13, x + 15, y + 15), row in (2, 3)),
                ):
                    if has_shore:
                        draw.rectangle(shore, fill=sand)
    return image


def wind_grass():
    """4 frames. The blades bend to the right and back."""
    image = new(4 * TILE, TILE, "#78c850")
    draw = ImageDraw.Draw(image)
    for frame, bend in enumerate((0, 1, 2, 1)):
        for x, y in ((3, 4), (11, 4), (7, 10)):
            left = frame * TILE + x
            draw.rectangle((left, y + 2, left, y + 3), fill="#308040")
            draw.rectangle((left + bend, y, left + bend, y + 1), fill="#308040")
    return image


def character(color):
    """3 walk frames and 2 idle frames per row. Rows face down, up, left, right."""
    image = new(5 * TILE, 4 * 2 * TILE)
    draw = ImageDraw.Draw(image)
    for row, letter in enumerate("DULR"):
        for frame in range(5):
            x, y = frame * TILE, row * 2 * TILE
            draw.rectangle((x + 4, y + 9, x + 11, y + 16), fill="#f0c8a0", outline=INK)
            draw.rectangle((x + 2, y + 17, x + 13, y + 28), fill=color, outline=INK)
            text(image, (x + 4, y + 19), letter, PAPER)
            # The idle frames show hair that moves to one side and back.
            hair = x + (4, 4, 4, 5, 6)[frame]
            draw.rectangle((hair, y + 7, hair + 5, y + 9), fill=INK)
            # The feet show the step: both, left, right. Both are down in the idle frames.
            if frame != 2:
                draw.rectangle((x + 4, y + 29, x + 6, y + 31), fill=INK)
            if frame != 1:
                draw.rectangle((x + 9, y + 29, x + 11, y + 31), fill=INK)
    return image


def dog():
    """Like a character, but only in the lower half of each frame."""
    image = new(5 * TILE, 4 * 2 * TILE)
    draw = ImageDraw.Draw(image)
    for row, letter in enumerate("DULR"):
        for frame in range(5):
            x, y = frame * TILE, row * 2 * TILE + TILE
            draw.rectangle((x + 2, y + 5, x + 13, y + 13), fill="#c08040", outline=INK)
            text(image, (x + 4, y + 6), letter, PAPER)
            # The idle frames wag the tail.
            tail = x + (7, 7, 7, 5, 9)[frame]
            draw.rectangle((tail, y + 2, tail + 1, y + 5), fill=INK)
            if frame != 2:
                draw.rectangle((x + 3, y + 14, x + 5, y + 15), fill=INK)
            if frame != 1:
                draw.rectangle((x + 10, y + 14, x + 12, y + 15), fill=INK)
    return image


def clothes(color, *parts, hidden_from_behind=False):
    """Lies over a character, with the same frames. Each part is a box inside of a frame."""
    image = new(5 * TILE, 4 * 2 * TILE)
    draw = ImageDraw.Draw(image)
    for row in range(4):
        if hidden_from_behind and row == 1:
            continue
        for frame in range(5):
            x, y = frame * TILE, row * 2 * TILE
            for left, top, right, bottom in parts:
                draw.rectangle((x + left, y + top, x + right, y + bottom), fill=color, outline=INK)
    return image


def sign():
    image = new(TILE, TILE)
    draw = ImageDraw.Draw(image)
    draw.rectangle((6, 11, 9, 15), fill="#805030", outline=INK)
    draw.rectangle((1, 1, 14, 11), fill="#c8a078", outline=INK)
    text(image, (4, 3), "S", INK)
    return image


def puzzle_board():
    image = new(TILE, TILE)
    draw = ImageDraw.Draw(image)
    draw.rectangle((0, 2, 15, 13), fill="#805030", outline=INK)
    draw.rectangle((2, 4, 13, 11), fill="#e8d8a8")
    text(image, (4, 4), "?", INK)
    return image


def solved_mark():
    """Lies over the puzzle board, in its upper right corner."""
    image = new(TILE, TILE)
    draw = ImageDraw.Draw(image)
    draw.rectangle((8, 0, 15, 7), fill="#30a040", outline=INK)
    draw.line((10, 3, 11, 5), fill=PAPER)
    draw.line((11, 5, 13, 2), fill=PAPER)
    return image


def gate():
    image = new(TILE, TILE)
    draw = ImageDraw.Draw(image)
    for y in (2, 9):
        draw.rectangle((0, y, 15, y + 4), fill="#805030", outline=INK)
    draw.rectangle((5, 0, 10, 15), fill="#c8a078", outline=INK)
    return image


def boulder():
    image = new(TILE, TILE)
    draw = ImageDraw.Draw(image)
    draw.ellipse((0, 0, 15, 15), fill="#a09088", outline=INK)
    text(image, (4, 4), "O", INK)
    return image


def plate():
    image = new(TILE, TILE)
    draw = ImageDraw.Draw(image)
    draw.rectangle((1, 1, 14, 14), fill="#e8c040", outline=INK)
    draw.rectangle((4, 4, 11, 11), outline=INK)
    return image


def statue():
    image = new(TILE, TILE)
    draw = ImageDraw.Draw(image)
    draw.rectangle((1, 11, 14, 15), fill="#707888", outline=INK)
    draw.rectangle((3, 0, 12, 11), fill="#a8b0c0", outline=INK)
    text(image, (4, 2), "?", INK)
    return image


def exclamation():
    image = new(TILE, TILE)
    draw = ImageDraw.Draw(image)
    draw.rectangle((2, 1, 13, 14), fill=PAPER, outline=INK)
    text(image, (4, 4), "!", "#d03030")
    return image


def building(columns, rows, label, roof):
    """The upper half is the roof with a label. The door is in the middle of the bottom row."""
    width, height = columns * TILE, rows * TILE
    image = new(width, height, "#c8a078")
    draw = ImageDraw.Draw(image)
    draw.rectangle((0, 0, width - 1, height - 1), outline=INK)
    draw.rectangle((0, 0, width - 1, height // 2 - 1), fill=roof, outline=INK)
    text(image, ((width - 8 * len(label)) // 2, height // 4 - 4), label, PAPER)
    door = columns // 2
    for column in range(1, columns - 1, 2):
        if column != door:
            x, y = column * TILE, height - TILE
            draw.rectangle((x + 3, y - 6, x + 12, y + 5), fill="#5098e0", outline=INK)
    draw.rectangle((door * TILE + 1, height - TILE, door * TILE + 14, height - 1), fill="#805030", outline=INK)
    return image


def chess_pieces(white=PAPER, black=INK):
    image = new(6 * TILE, 2 * TILE)
    draw = ImageDraw.Draw(image)
    for row, (fill, ink) in enumerate(((white, black), (black, white))):
        for column, letter in enumerate("KQRBNP"):
            x, y = column * TILE, row * TILE
            draw.rectangle((x + 2, y + 2, x + 13, y + 13), fill=fill, outline=ink)
            text(image, (x + 4, y + 4), letter, ink)
    return image


def chess_board(light="#e8d8a8", dark="#88a060"):
    image = new(2 * TILE, TILE, light)
    image.paste(dark, (TILE, 0, 2 * TILE, TILE))
    return image


def text_box():
    image = new(24, 24)
    draw = ImageDraw.Draw(image)
    draw.rectangle((0, 0, 23, 23), fill=INK)
    draw.rectangle((1, 1, 22, 22), fill="#5098e0")
    draw.rectangle((3, 3, 20, 20), fill=PAPER, outline=INK)
    return image


def cursor():
    image = new(8, 8)
    ImageDraw.Draw(image).polygon(((2, 0), (6, 3), (6, 4), (2, 7)), fill=INK)
    return image


def advance_arrow():
    image = new(8, 8)
    ImageDraw.Draw(image).polygon(((0, 2), (7, 2), (4, 5), (3, 5)), fill=INK)
    return image


def board_markers():
    """Cursor, highlight, free target, capture."""
    image = new(4 * TILE, TILE)
    draw = ImageDraw.Draw(image)
    draw.rectangle((0, 0, 15, 15), outline="#d05848", width=2)
    draw.rectangle((16, 0, 31, 15), fill="#f0d860")
    draw.rectangle((38, 6, 41, 9), fill="#5098e0", outline=INK)
    for x, y in ((48, 0), (60, 0), (48, 12), (60, 12)):
        draw.rectangle((x, y, x + 3, y + 3), fill="#5098e0", outline=INK)
    return image


def board_controls():
    """Squares held by the player and by the opponent."""
    image = new(2 * TILE, TILE)
    draw = ImageDraw.Draw(image)
    draw.rectangle((0, 0, 15, 15), fill="#88d078")
    draw.rectangle((16, 0, 31, 15), fill="#f09888")
    return image


def board_numbers():
    """1 to 9 in small letters. The first row is for the player, the second for the opponent."""
    glyphs = (
        "010110010010111", "111001111100111", "111001111001111", "101101111001001",
        "111100111001111", "111100111101111", "111001001001001", "111101111101111", "111101111001111",
    )
    image = new(9 * 8, 2 * 8)
    draw = ImageDraw.Draw(image)
    for row, colour in enumerate(("#107030", "#b01828")):
        for column, glyph in enumerate(glyphs):
            left, top = column * 8 + 1 + row, row * 8 + row
            draw.rectangle((left, top, left + 4, top + 6), fill=PAPER)
            for i, bit in enumerate(glyph):
                if bit == "1":
                    draw.point((left + 1 + i % 3, top + 1 + i // 3), fill=colour)
    return image


def touch_pad(size):
    """Free, then with up, down, left and right pressed."""
    image = new(5 * size, size)
    draw = ImageDraw.Draw(image)
    low, high = size // 3, size - size // 3 - 1  # The arms are between these.
    end, letter = size - 1, (low - 8) // 2
    arms = ((low, 0, high, low - 1), (low, high + 1, high, end), (0, low, low - 1, high), (high + 1, low, end, high))
    for frame in range(5):
        x = frame * size
        draw.rectangle((x + low, 0, x + high, end), fill=GREY, outline=PAPER)
        draw.rectangle((x, low, x + end, high), fill=GREY, outline=PAPER)
        draw.rectangle((x + low, low, x + high, high), fill=GREY)
        for arm, (left, top, right, bottom) in enumerate(arms, start=1):
            if arm == frame:
                draw.rectangle((x + left, top, x + right, bottom), fill=PAPER)
            text(image, (x + left + letter, top + letter), "UDLR"[arm - 1], INK if arm == frame else PAPER)
    return image


def touch_buttons(width, height, labels, shape):
    """One column per label. Rows: free, pressed."""
    image = new(len(labels) * width, 2 * height)
    draw = ImageDraw.Draw(image)
    for row, (fill, ink) in enumerate(((GREY, PAPER), (PAPER, INK))):
        for column, label in enumerate(labels):
            x, y = column * width, row * height
            getattr(draw, shape)((x, y, x + width - 1, y + height - 1), fill=fill, outline=PAPER)
            text(image, (x + (width - 8 * len(label)) // 2, y + (height - 8) // 2), label, ink)
    return image


def battle_background():
    image = new(240, 160, "#308040")
    ImageDraw.Draw(image).rectangle((4, 12, 139, 147), fill="#805030", outline=INK)
    return image


def world_map_background():
    image = new(240, 160, "#5098e0")
    draw = ImageDraw.Draw(image)
    draw.rectangle((16, 40, 223, 151), fill="#a8d878", outline=INK)
    return image


def world_map_icons():
    """A city, a route across and a route down. Unknown places are grey in the second row."""
    image = new(3 * TILE, 2 * TILE)
    draw = ImageDraw.Draw(image)
    for row, (city, route) in enumerate((("#d05848", "#e8d090"), ("#989898", "#b8b8b8"))):
        y = row * TILE
        draw.rectangle((2, y + 2, 13, y + 13), fill=city, outline=INK)
        draw.rectangle((TILE, y + 6, 2 * TILE - 1, y + 9), fill=route)
        draw.rectangle((2 * TILE + 6, y, 2 * TILE + 9, y + 15), fill=route)
    return image


def world_map_marker():
    image = new(TILE, TILE)
    draw = ImageDraw.Draw(image)
    draw.rectangle((4, 4, 11, 11), fill=PAPER, outline=INK)
    draw.rectangle((6, 6, 9, 9), fill="#3050c0")
    return image


def title_background():
    image = new(240, 160, "#5098e0")
    image.paste("#78c850", (0, 112, 240, 160))
    return image


def title_logo():
    image = new(160, 32)
    text(image, (10, 10), "CHESS RPG", INK, 16)
    text(image, (8, 8), "CHESS RPG", PAPER, 16)
    return image


PLACEHOLDERS = {
    "tiles/overworld.png": overworld_tiles,
    "tiles/indoor.png": indoor_tiles,
    "tiles/rookford.png": rookford_tiles,
    "tiles/bay.png": bay_tiles,
    "tiles/snow.png": snow_tiles,
    "tiles/cave.png": cave_tiles,
    "tiles/arena.png": arena_tiles,
    "tiles/water.png": water,
    "tiles/wind_grass.png": wind_grass,
    "characters/player.png": lambda: character("#d05848"),
    "characters/npc.png": lambda: character("#5868b0"),
    "characters/friend.png": lambda: character("#308040"),
    "characters/teacher.png": lambda: character("#805030"),
    "characters/student.png": lambda: character("#585870"),
    "characters/champion.png": lambda: character("#8848a0"),
    "characters/scout.png": lambda: character("#b08020"),
    "characters/opening_teacher.png": lambda: character("#208888"),
    "characters/coach.png": lambda: character("#c06028"),
    "characters/shopkeeper.png": lambda: character("#a04070"),
    "characters/hiker.png": lambda: character("#6a7a28"),
    "characters/picnicker.png": lambda: character("#e07090"),
    "characters/ranger.png": lambda: character("#286858"),
    "characters/arena_player.png": lambda: character("#4048a0"),
    "characters/arena_leader.png": lambda: character("#201818"),
    "characters/fisher.png": lambda: character("#c8a030"),
    "characters/sailor.png": lambda: character("#304890"),
    "characters/bay_player.png": lambda: character("#30a0a8"),
    "characters/bay_leader.png": lambda: character("#e87848"),
    "characters/skier.png": lambda: character("#e84878"),
    "characters/villager.png": lambda: character("#a86848"),
    "characters/snow_player.png": lambda: character("#7088b8"),
    "characters/snow_leader.png": lambda: character("#5828a0"),
    "characters/nell.png": lambda: character("#e870b0"),
    "characters/dog.png": dog,
    "objects/boulder.png": boulder,
    "objects/plate.png": plate,
    "objects/statue.png": statue,
    "objects/sign.png": sign,
    "objects/puzzle_board.png": puzzle_board,
    "objects/solved_mark.png": solved_mark,
    "objects/gate.png": gate,
    "objects/exclamation.png": exclamation,
    "buildings/player_house.png": lambda: building(5, 4, "HOME", "#d05848"),
    "buildings/friend_house.png": lambda: building(5, 4, "FRIEND", "#308040"),
    "buildings/town_house_1.png": lambda: building(5, 4, "HOUSE1", "#5868b0"),
    "buildings/town_house_2.png": lambda: building(5, 4, "HOUSE2", "#805030"),
    "buildings/shop.png": lambda: building(5, 4, "SHOP", "#a04070"),
    "buildings/school.png": lambda: building(9, 5, "SCHOOL", "#585870"),
    "buildings/arena.png": lambda: building(9, 5, "ARENA", "#c03848"),
    "buildings/rookford_house_1.png": lambda: building(4, 5, "HS 1", "#506078"),
    "buildings/rookford_house_2.png": lambda: building(4, 5, "HS 2", "#786050"),
    "buildings/rookford_house_3.png": lambda: building(6, 4, "HOUSE3", "#506078"),
    "buildings/bay_arena.png": lambda: building(9, 5, "ARENA", "#3078c0"),
    "buildings/bay_house_1.png": lambda: building(5, 4, "HUT 1", "#e8a060"),
    "buildings/bay_house_2.png": lambda: building(4, 4, "HUT2", "#50b0a0"),
    "buildings/bay_shop.png": lambda: building(6, 4, "SHOP", "#e86858"),
    "buildings/snow_arena.png": lambda: building(9, 5, "ARENA", "#7088b8"),
    "buildings/snow_house_1.png": lambda: building(5, 5, "CABIN", "#b8c8d8"),
    "buildings/snow_house_2.png": lambda: building(4, 4, "HUT", "#88a0b8"),
    "buildings/snow_house_3.png": lambda: building(7, 4, "LODGE", "#a8b8c8"),
    "buildings/cave_entrance.png": lambda: building(3, 3, "CAV", "#605048"),
    "pieces/classic.png": chess_pieces,
    "pieces/marble.png": lambda: chess_pieces("#e0e8f0", "#506078"),
    "pieces/forest.png": lambda: chess_pieces("#d8f0b8", "#184828"),
    "pieces/fire_and_ice.png": lambda: chess_pieces("#a8e8f8", "#a02818"),
    "pieces/golden.png": lambda: chess_pieces("#f8d848", "#602878"),
    "boards/classic.png": chess_board,
    "boards/wooden.png": lambda: chess_board("#e0b880", "#a87048"),
    "boards/ocean.png": lambda: chess_board("#c0e0f0", "#5890c0"),
    "boards/candy.png": lambda: chess_board("#f8e0e8", "#e080a8"),
    "boards/royal.png": lambda: chess_board("#f0e0a0", "#9068b8"),
    "clothes/red_cap.png": lambda: clothes("#d83030", (3, 5, 12, 9)),
    "clothes/scarf.png": lambda: clothes("#e08030", (3, 16, 12, 19)),
    "clothes/sunglasses.png": lambda: clothes("#404060", (3, 11, 12, 13), hidden_from_behind=True),
    "clothes/top_hat.png": lambda: clothes("#383850", (4, 0, 11, 7), (2, 7, 13, 9)),
    "clothes/crown.png": lambda: clothes("#f8d848", (3, 5, 12, 9), (3, 2, 5, 5), (7, 2, 9, 5), (10, 2, 12, 5)),
    "ui/text_box.png": text_box,
    "ui/cursor.png": cursor,
    "ui/advance_arrow.png": advance_arrow,
    "ui/board_markers.png": board_markers,
    "ui/board_controls.png": board_controls,
    "ui/board_numbers.png": board_numbers,
    "ui/touch_pad.png": lambda: touch_pad(48),
    "ui/touch_pad_medium.png": lambda: touch_pad(64),
    "ui/touch_pad_large.png": lambda: touch_pad(80),
    "ui/touch_round_buttons.png": lambda: touch_buttons(24, 24, ("A", "B"), "ellipse"),
    "ui/touch_round_buttons_medium.png": lambda: touch_buttons(32, 32, ("A", "B"), "ellipse"),
    "ui/touch_round_buttons_large.png": lambda: touch_buttons(40, 40, ("A", "B"), "ellipse"),
    "ui/touch_flat_buttons.png": lambda: touch_buttons(48, 16, ("L", "R", "START", "SELECT"), "rectangle"),
    "ui/touch_flat_buttons_medium.png": lambda: touch_buttons(64, 22, ("L", "R", "START", "SELECT"), "rectangle"),
    "ui/touch_flat_buttons_large.png": lambda: touch_buttons(80, 26, ("L", "R", "START", "SELECT"), "rectangle"),
    "ui/battle_background.png": battle_background,
    "ui/world_map_background.png": world_map_background,
    "ui/world_map_icons.png": world_map_icons,
    "ui/world_map_marker.png": world_map_marker,
    "ui/title_background.png": title_background,
    "ui/title_logo.png": title_logo,
}


def generate(directory):
    """Write the missing files and return their names."""
    created = []
    for name, draw in PLACEHOLDERS.items():
        path = os.path.join(directory, name)
        if os.path.exists(path):
            continue
        os.makedirs(os.path.dirname(path), exist_ok=True)
        draw().save(path)
        created.append(name)
    return created


if __name__ == "__main__":
    names = generate(os.path.join(ROOT, "assets"))
    print("\n".join(f"created assets/{name}" for name in names) or "nothing to create")
    sys.exit(0)
