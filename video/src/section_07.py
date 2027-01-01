"""Section 7, The reveal (4:15–4:45). Run ./Render.command 7 in video/."""

import csv

import numpy as np
from manim import (
    BLACK, BLUE_B, DOWN, GREY_B, LEFT, PI, RIGHT, UP, WHITE,
    Create, DashedLine, Dot, FadeIn, FadeOut, LaggedStart, Line,
    Rotate, Scene, ShowPassingFlash, Succession, Transform, TransformFromCopy, VGroup,
    VMobject, Wait, Write, smooth,
)

from section_01 import CSV_FILE, GOLD, RADIUS, SIDE, draw_path, opening_points, path_orders
from section_02 import LEFT_PANE, RIGHT_PANE, pane, title_art
from section_03 import label, previous_frame
from section_04 import pair_lengths, step_lengths


def ruler_points(points, order, y):
    """A straight path with 19 steps. Its right endpoint reads the mean."""
    steps = step_lengths(points, order)
    running = np.r_[0, steps.cumsum()] / len(steps)
    # Keep the dot identities even when starting from the shuffled path.
    return [on_scale(value, y) for value in running[np.argsort(order)]]


def on_scale(value, y):
    return (21.6 * value - 5.36) * RIGHT + y * UP


def move_path(dots, route, order, targets):
    """Move each vertex and its two incident segments together."""
    straight = route.copy().set_points_as_corners([targets[i] for i in order])
    return [Transform(route, straight),
            *(dot.animate.move_to(p) for dot, p in zip(dots, targets))]


class TheReveal(Scene):
    def construct(self):
        self.camera.background_color = BLACK
        self.raw = np.array(opening_points())
        self.points = self.raw / SIDE  # Unit-square distances, as in the R analysis.
        self.orders = path_orders()
        self.colours = (BLUE_B, GOLD)
        self.centres = (LEFT_PANE, RIGHT_PANE)
        self.fields = [VGroup(*(Dot(centre + p, radius=RADIUS) for p in self.raw))
                       .set_z_index(2) for centre in self.centres]
        self.boxes = VGroup(*(pane(centre) for centre in self.centres))
        self.replay()
        self.measure()
        self.outro()

    def replay(self):
        # 4:15–4:21.4. Restore the exact two paths from the opening puzzle.
        letters = VGroup(*(label(f"${char}$", 0.48, centre + 3.29 * DOWN, colour)
                           for char, centre, colour in zip("AB", self.centres, self.colours)))
        question = label("Which path came from a person?", 0.62, 3.25 * UP, max_width=12.5)
        still = previous_frame("06-PredictingMovement.mp4")
        self.add(self.boxes, *self.fields, letters)
        if still is not None:
            self.add(still)
            self.play(FadeOut(still), run_time=1.0)
        else:
            self.wait(1.0)
        traced = [draw_path(dots, order, colour) for dots, order, colour
                  in zip(self.fields, self.orders, self.colours)]
        self.routes = [triplet[0] for triplet in traced]
        self.play(*(anim for _, _, pair in traced for anim in pair),
                  Succession(Write(question, run_time=1.2), Wait(2.5)), run_time=3.7)
        self.play(*(FadeOut(tip) for _, tip, _ in traced), run_time=0.3)
        self.wait(1.4)

        # 4:21.4–4:24.8. Highlight the answer before labelling the shuffle.
        replies = VGroup()
        for letter, centre, word in zip(letters, self.centres, ("Shuffled", "Recorded")):
            answer = label(word, 0.46, centre, WHITE)
            replies.add(VGroup(letter.copy(), answer).arrange(RIGHT, buff=0.29)
                        .move_to(centre + 3.29 * DOWN))
        glow = self.routes[1].copy().set_stroke(WHITE, 6).set_z_index(1)
        self.play(FadeOut(question), self.routes[0].animate.set_stroke(opacity=0.33),
                  self.boxes[1].animate.set_stroke(GOLD, 3.4),
                  letters[1].animate.move_to(replies[1][0]), run_time=0.5)
        self.play(Write(replies[1][1]), ShowPassingFlash(glow, time_width=0.26), run_time=1.3)
        self.play(letters[0].animate.move_to(replies[0][0]),
                  self.routes[0].animate.set_stroke(opacity=1), run_time=0.4)
        self.play(Write(replies[0][1]), run_time=0.6)
        self.wait(0.6)
        self.letters = letters
        self.names = VGroup(replies[0][1], replies[1][1])

    def measure(self):
        # 4:24.8–4:33. Both means fall below the exact random-order expectation.
        rows = (1.26, -0.48)
        heading = label("Mean step length", 0.62, 3.10 * UP)
        bottom = -1.62
        axis = VGroup(Line(on_scale(0, bottom), on_scale(0.5, bottom),
                           color=GREY_B, stroke_width=1.8))
        for i in range(6):
            at = on_scale(i / 10, bottom)
            axis.add(Line(at, at + 0.12 * DOWN, stroke_width=1.7),
                     label(f"${i / 10:g}$", 0.30, at + 0.45 * DOWN))

        moves, numbers = [], VGroup()
        for dots, route, order, letter, y, colour in zip(
                self.fields, self.routes, self.orders, self.letters, rows, self.colours):
            end = ruler_points(self.points, order, y)
            moves.extend(move_path(dots, route, order, end))
            moves.append(letter.animate.move_to(on_scale(0, y) + 0.72 * LEFT))
            mean = step_lengths(self.points, order).mean()
            number = label(f"${mean:.4f}$", 0.43, on_scale(mean, y) + 0.55 * UP, colour)
            numbers.add(number.shift(0.82 * LEFT))

        expected = np.mean(list(pair_lengths(self.points).values()))
        marker = DashedLine(on_scale(expected, bottom), on_scale(expected, 2.32),
                            color=WHITE, stroke_width=2.6, dash_length=0.095)
        reference = label(f"Random-order mean   $bb(E)[T] = {expected:.4f}$",
                          0.49, 3.04 * DOWN, max_width=12)
        shortfalls = VGroup(*(DashedLine(on_scale(step_lengths(self.points, order).mean(), y),
                                         on_scale(expected, y), dash_length=0.071,
                                         stroke_width=2.7, color=colour)
                              for order, y, colour in zip(self.orders, rows, self.colours)))
        self.play(FadeOut(self.boxes), FadeOut(self.names), run_time=0.5)
        self.play(*moves, Write(heading),
                  Succession(Wait(1.25), FadeIn(axis, run_time=0.65)), run_time=1.9)
        self.play(Write(numbers), run_time=0.9)
        self.wait(0.6)
        self.play(Create(marker), Write(reference), run_time=1.2)
        self.play(Create(shortfalls[1]), run_time=0.6)
        self.play(Create(shortfalls[0]), run_time=0.5)
        self.wait(2.0)
        self.annotations = VGroup(heading, self.letters, axis, numbers, marker, reference, shortfalls)

    def outro(self):
        # 4:33–4:38. These eight rounds all came from one sitting.
        field, route = self.fields[1], self.routes[1]
        target = LEFT_PANE + 0.91 * self.raw
        frame = pane(LEFT_PANE).scale(0.91)
        self.play(FadeOut(self.annotations), FadeOut(self.routes[0]), FadeOut(self.fields[0]),
                  run_time=0.7)
        heading = label("One session", 0.60, RIGHT_PANE + 2.42 * UP)
        self.play(*move_path(field, route, self.orders[1], target),
                  FadeIn(frame), Write(heading), run_time=1.3)
        rounds = session_windows()
        # The enlarged path is round one. Carry it into the grid before adding the rest.
        self.play(TransformFromCopy(VGroup(frame, route), rounds[0]), run_time=0.7)
        self.play(LaggedStart(*(FadeIn(box, shift=0.13 * UP)
                                for box in rounds[1:]), lag_ratio=0.18), run_time=1.1)
        self.wait(1.2)

        # 4:38–4:45. Bring the original twenty dots back to the title's circle.
        chords, circle, title = title_art()
        centre = circle.get_center()
        angles = np.arctan2(self.raw[:, 1], self.raw[:, 0])
        rank = np.argsort(np.argsort(angles))
        positions = [circle[(i + 10) % len(circle)].get_center() for i in rank]
        self.play(FadeOut(VGroup(frame, heading, rounds)), FadeOut(route), run_time=0.6)
        self.play(*(dot.animate.move_to(pos).scale(0.76) for dot, pos in zip(field, positions)),
                  run_time=1.1)

        right = 2.28 * RIGHT
        lines = VGroup(
            label("Would you tap", 0.73, right + 1.41 * UP, max_width=8.15),
            label("the same way", 0.69, right + 0.42 * UP, max_width=8.15),
            label("_a week later?_", 0.74, right + 0.64 * DOWN, GOLD, max_width=8.15),
        )
        underline = title[2].set_y(-1.42)
        credit = title[3].set_y(-2.00)
        self.play(LaggedStart(*(Create(family) for family in chords), lag_ratio=0.1),
                  LaggedStart(*(Write(line) for line in lines), lag_ratio=0.40), run_time=2.0)
        self.play(Rotate(VGroup(chords, field), angle=PI / 10, about_point=centre,
                         rate_func=smooth, run_time=2.5),
                  Create(underline, run_time=0.6),
                  FadeIn(credit, shift=0.10 * UP, run_time=0.9))
        self.play(FadeOut(VGroup(chords, field, lines, underline, credit)), run_time=0.7)
        self.wait(0.1)


def session_windows():
    """Show the actual eight paths from the session used in the puzzle."""
    with CSV_FILE.open(encoding="utf-8") as source:
        taps = list(csv.DictReader(source))
    windows = VGroup()
    for r in range(1, 9):
        rows = [tap for tap in taps if int(tap["round"]) == r]
        if [int(tap["tap"]) for tap in rows] != list(range(1, 21)):
            raise ValueError(f"Incomplete tap sequence in round {r}")
        points = [np.array([float(tap["x"]) - 0.5, 0.5 - float(tap["y"]), 0])
                  for tap in rows]
        trail = VMobject().set_points_as_corners(points)
        trail.set_stroke(GOLD if r == 1 else WHITE, 2.0)
        border = pane(np.zeros(3)).scale(1 / SIDE)
        if r == 1:
            border.set_stroke(GOLD, 2.5)
        windows.add(VGroup(border, trail).scale(1.40))
    return windows.arrange_in_grid(rows=2, cols=4, buff=0.28).move_to(RIGHT_PANE + 0.18 * DOWN)
