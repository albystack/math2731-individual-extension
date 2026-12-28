"""Section 1 of The Geometry of Human Randomness (25 seconds).

Install the Typst CLI, then run these commands in the video folder
    python3 -m pip install -r requirements.txt
    ./Render.command
"""

import csv
import random
import subprocess
from pathlib import Path
from tempfile import TemporaryDirectory

import numpy as np
from manim import (
    BLACK, BLUE_B, BLUE_C, DOWN, GREY_B, LEFT, PI, RIGHT, TAU, UP, WHITE, YELLOW,
    Arrow, Circle, Create, Dot, FadeIn, FadeOut, GrowArrow, GrowFromCenter,
    LaggedStart, Line, LineJointType, Rotate, Scene, ShowPassingFlash, Square, Succession,
    SVGMobject, Uncreate, UpdateFromAlphaFunc,
    VGroup, VMobject, Wait, Write, linear, smooth,
)

# Pin the example so a new submission cannot change the puzzle or its answer.
CSV_FILE = Path(__file__).resolve().parents[1] / "results" / "scatter-S927B8832667D.csv"
SIDE = 5.32
RADIUS = 0.068
GOLD = "#FFD45B"


def opening_points():
    """Read round one. The phone measures y downwards, Manim measures it upwards."""
    with CSV_FILE.open(encoding="utf-8") as source:
        taps = [row for row in csv.DictReader(source) if row["round"] == "1"]
    if [int(tap["tap"]) for tap in taps] != list(range(1, 21)):
        raise ValueError("The opening round needs 20 taps in their recorded order.")
    return [
        SIDE * np.array([float(tap["x"]) - 0.5, 0.5 - float(tap["y"]), 0])
        for tap in taps
    ]


def path_orders():
    """Use the same two orders again for the reveal in section 7."""
    recorded = list(range(20))
    shuffled = recorded.copy()
    random.Random(2731).shuffle(shuffled)
    return shuffled, recorded


def lettering(source, height):
    """Typeset each label as vector outlines with Typst's built-in fonts."""
    style = '''
    #set page(width: auto, height: auto, margin: 1pt, fill: none)
    #set text(font: "New Computer Modern", size: 36pt)
    '''
    with TemporaryDirectory() as folder:
        svg = Path(folder) / "label.svg"
        subprocess.run(
            ["typst", "compile", "--format", "svg", "-", str(svg)],
            input=style + source, text=True, check=True,
        )
        return SVGMobject(str(svg), height=height).set_color(WHITE)


def tap(dot):
    ripple = Circle(radius=RADIUS, stroke_width=1.8).move_to(dot)
    ripple.set_stroke(color=WHITE, opacity=0)

    def expand(ring, t):
        ring.width = 2 * RADIUS * (1 + 2.8 * t)
        ring.set_stroke(opacity=min(1, 12 * t) * (1 - t) ** 2)

    return LaggedStart(
        GrowFromCenter(dot, run_time=0.16),
        UpdateFromAlphaFunc(ripple, expand, rate_func=linear, run_time=0.42, remover=True),
        lag_ratio=0.15,
    )


def draw_path(dots, order, colour):
    """Move the pen one tap at a time, with equal timing on both sides."""
    vertices = [dots[i].get_center() for i in order]
    path = VMobject(joint_type=LineJointType.ROUND)
    path.set_points_as_corners(vertices).set_stroke(colour, 3.8)
    pen = Dot(vertices[0], radius=0.10, color=colour).set_z_index(1)
    ring = Circle(radius=1, color=colour, stroke_width=2).set_z_index(1)

    def move_pen(marker, alpha):
        steps = alpha * (len(vertices) - 1)
        i = min(int(steps), len(vertices) - 2)
        u = steps - i
        point = (1 - u) * vertices[i] + u * vertices[i + 1]
        marker[0].move_to(point)
        marker[1].move_to(vertices[i])
        marker[1].width = 0.17 + 0.34 * u
        marker[1].set_stroke(opacity=(1 - u) ** 2)

    marker = VGroup(pen, ring)
    animations = (
        Create(path, rate_func=linear),
        UpdateFromAlphaFunc(marker, move_pen, rate_func=linear),
    )
    return path, marker, animations


class OpeningPuzzle(Scene):
    def construct(self):
        self.camera.background_color = BLACK

        # 0:00–0:03.2  Introduce the locations without giving away the tap order.
        dots = VGroup(*(Dot(p, radius=RADIUS) for p in opening_points())).set_z_index(2)
        frame = Square(side_length=SIDE, color=GREY_B, stroke_width=1.8)
        VGroup(frame, dots).shift(0.35 * DOWN)
        heading = lettering("$20$ dots", 0.49).move_to(3.09 * UP)
        falling = sorted(dots, key=lambda dot: -dot.get_y())
        self.play(
            Create(frame, run_time=1.05),
            Write(heading, run_time=1.25),
            Succession(
                Wait(0.4),
                LaggedStart(*(tap(d) for d in falling), lag_ratio=0.22, run_time=2.4),
            ),
        )
        self.wait(0.4)

        # 0:03.2–0:05.4  Duplicate the same field and count the possible orders.
        other = dots.copy()
        result = lettering("$20!$ possible orders", 0.61)
        result[:3].set_color(YELLOW)
        arrow = Arrow(0.59 * LEFT, 0.59 * RIGHT, buff=0, stroke_width=2.5,
                      max_tip_length_to_length_ratio=0.16)
        first = heading.copy()
        VGroup(first, arrow, result).arrange(RIGHT, buff=0.32).move_to(3.26 * UP)
        result.shift((first[0].get_y() - result[0].get_y()) * UP)
        letters = VGroup(
            lettering("$A$", 0.48).set_color(BLUE_B).move_to(3.20 * LEFT + 3.29 * DOWN),
            lettering("$B$", 0.48).set_color(GOLD).move_to(3.20 * RIGHT + 3.29 * DOWN),
        )

        # Widen the original square before opening a seam between the two copies.
        half = SIDE / 2
        gap = 3.20 - half
        borders = VGroup(frame.copy(), frame.copy()).arrange(RIGHT, buff=0)
        self.play(
            frame.animate.stretch(2, 0).set_y(0),
            dots.animate.shift(half * LEFT + 0.35 * UP),
            other.animate.shift(half * RIGHT + 0.35 * UP),
            heading.animate.move_to(first), run_time=0.8,
        )
        self.remove(frame)
        left = VGroup(borders[0], dots)
        right = VGroup(borders[1], other)
        self.play(left.animate.shift(gap * LEFT), right.animate.shift(gap * RIGHT),
                  run_time=0.4)
        self.play(
            LaggedStart(GrowArrow(arrow), Write(result[:3]), Write(result[3:]),
                        lag_ratio=0.24),
            FadeIn(letters, shift=0.12 * UP),
            run_time=1,
        )

        # 0:05.4–0:15.8  Trace the two paths and leave time to choose.
        order_a, order_b = path_orders()
        path_a, tip_a, animations_a = draw_path(dots, order_a, BLUE_B)
        path_b, tip_b, animations_b = draw_path(other, order_b, GOLD)
        self.play(*animations_a, *animations_b, run_time=6)
        question = lettering("Which path came from a person?", 0.62).move_to(3.25 * UP)
        self.play(
            FadeOut(VGroup(heading, arrow, result), shift=0.15 * UP),
            FadeOut(tip_a), FadeOut(tip_b), run_time=0.3,
        )
        self.play(Write(question), run_time=1.1)
        self.wait(3)

        # 0:15.8–0:18.5  Unwind the paths, then reunite the identical points.
        self.play(
            Uncreate(path_a), Uncreate(path_b),
            FadeOut(question), FadeOut(letters), run_time=1.3,
        )
        self.play(left.animate.shift(gap * RIGHT), right.animate.shift(gap * LEFT),
                  run_time=0.4)
        self.remove(*borders)
        self.play(
            frame.animate.stretch(0.5, 0),
            dots.animate.shift(half * RIGHT),
            other.animate.shift(half * LEFT),
            run_time=1,
        )
        self.remove(other)
        self.title_sequence(frame, dots)

    def title_sequence(self, frame, dots):
        # 0:18.5–0:25  Arrange the same 20 points around a circle for the title.
        centre = 4.29 * LEFT
        around = sorted(dots, key=lambda d: np.arctan2(d.get_y(), d.get_x()))
        vertices = [
            centre + 2.14 * np.array([np.cos(a), np.sin(a), 0])
            for a in np.linspace(-PI, PI, len(dots), endpoint=False)
        ]
        title = lettering("The Geometry", 0.86).move_to(2.29 * RIGHT + 1.03 * UP)
        subtitle = lettering("_of Human Randomness_", 0.66).move_to(2.29 * RIGHT)
        subtitle.set_color(BLUE_B)
        name = lettering("Alberto Rescigno", 0.36).move_to(2.29 * RIGHT + 1.35 * DOWN)
        self.play(
            FadeOut(frame, run_time=0.55),
            *(dot.animate(run_time=1.3).move_to(p).scale(0.76)
              for dot, p in zip(around, vertices)),
            Succession(Wait(0.7), Write(title, run_time=1.0)),
        )

        # Each unordered pair appears once. The last ten chords are diameters.
        chords = VGroup()
        for gap in range(1, 11):
            family = VMobject().set_stroke(BLUE_C, 1.55, opacity=0.48)
            for i in range(10 if gap == 10 else 20):
                family.start_new_path(vertices[i])
                family.add_line_to(vertices[(i + gap) % 20])
            chords.add(family)

        self.play(
            LaggedStart(*(Create(group) for group in chords), lag_ratio=0.12),
            Write(subtitle), run_time=1.6,
        )
        underline = Line(2.28 * LEFT, 2.28 * RIGHT, stroke_width=1.6, color=GREY_B)
        underline.move_to(2.29 * RIGHT + 0.74 * DOWN)
        self.play(
            Rotate(VGroup(chords, dots), angle=PI / 10, about_point=centre,
                   rate_func=smooth, run_time=2.6),
            Succession(
                Create(underline, run_time=0.55),
                ShowPassingFlash(underline.copy().set_stroke(GOLD, 4), time_width=0.45),
            ),
            FadeIn(name, shift=0.12 * UP, run_time=1.2),
        )
        self.wait(0.6)
