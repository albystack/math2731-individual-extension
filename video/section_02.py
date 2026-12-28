"""Section 2, The experiment (0:25–0:55). Run ./Render.command 2 in video/."""

import csv
from pathlib import Path

import numpy as np
from manim import (
    BLACK, BLUE_B, BLUE_C, DOWN, GREY_B, LEFT, PI, RIGHT, UP, WHITE,
    ArcBetweenPoints, Circle, Create, CubicBezier, DashedLine, Dot,
    FadeIn, FadeOut, GrowFromCenter, LaggedStart, Line, MoveAlongPath,
    Scene, ShowPassingFlash, Square, Succession, Uncreate, UpdateFromAlphaFunc,
    VGroup, VMobject, Wait, Write, linear,
)

from section_01 import GOLD, RADIUS, SIDE, lettering


RESULTS = Path(__file__).resolve().parents[1] / "results"
EXAMPLE = "scatter-S8E17935E6AFC.csv"  # One real session, distinct from the puzzle.
LEFT_PANE = 3.20 * LEFT
RIGHT_PANE = 3.20 * RIGHT
COLOURS = {"visible": BLUE_B, "hidden": GOLD}


def read_study(*, all_modes=False):
    """Keep taps in order, with the demonstration session first in the overlay."""
    example = RESULTS / EXAMPLE
    files = sorted(f for f in RESULTS.iterdir() if f.suffix.lower() == ".csv" and f != example)
    sessions, orders, ids = [], [], set()
    for file in [example, *files]:
        with file.open(encoding="utf-8-sig") as f:
            rows = list(csv.DictReader(f))
        names = {row["session"] for row in rows}
        if (len(names) != 1 or ids & names or len(rows) != 160
                or any(row["version"] != "sc1" for row in rows)):
            raise ValueError(f"Check the session in {file.name}")
        ids.update(names)
        modes = [row["mode"] for row in rows[::20]]
        if modes.count("visible") != 4 or modes.count("hidden") != 4:
            raise ValueError(f"Check the conditions in {file.name}")
        for i, row in enumerate(rows):
            if (int(row["round"]), int(row["tap"]), row["mode"]) != (
                i // 20 + 1, i % 20 + 1, modes[i // 20]
            ):
                raise ValueError(f"Check tap order in {file.name}")
        xy = np.array([[float(row["x"]), float(row["y"])] for row in rows])
        if not np.all((0 <= xy) & (xy <= 1)):
            raise ValueError(f"Check coordinates in {file.name}")
        # The phone uses a top-left origin. Centre the points and invert y for Manim.
        points = np.column_stack((xy[:, 0] - 0.5, 0.5 - xy[:, 1], np.zeros(len(xy))))
        sessions.append(points.reshape(8, 20, 3))
        orders.append(modes)
    if orders[0][:2] != ["visible", "hidden"]:
        raise ValueError("The demonstration needs a visible and then a hidden round.")
    study = np.array(sessions)
    if len(np.unique(study, axis=0)) != len(study):
        raise ValueError("Duplicate tap sequences. Check the results folder.")
    # The spacing comparison needs the randomised order from every session.
    return (np.array(orders) if all_modes else orders[0]), study


def pane(centre):
    return Square(side_length=SIDE, color=GREY_B, stroke_width=1.8).move_to(centre)


def title_art():
    """Rebuild the final pose of the opening in vectors so the dots can move on."""
    centre = 4.29 * LEFT
    angles = np.arange(20) * PI / 10
    points = [centre + 2.14 * np.array([np.cos(a), np.sin(a), 0]) for a in angles]
    dots = VGroup(*(Dot(p, radius=0.76 * RADIUS) for p in points)).set_z_index(2)
    chords = VGroup()
    for gap in range(1, 11):
        layer = VMobject().set_stroke(BLUE_C, 1.55, opacity=0.48)
        for i in range(10 if gap == 10 else 20):
            layer.start_new_path(points[i])
            layer.add_line_to(points[(i + gap) % 20])
        chords.add(layer)
    words = VGroup(
        lettering("The Geometry", 0.86).set_y(1.03),
        lettering("_of Human Randomness_", 0.66).set_color(BLUE_B),
        Line(2.28 * LEFT, 2.28 * RIGHT, stroke_width=1.6, color=GREY_B).set_y(-0.74),
        lettering("Alberto Rescigno", 0.36).set_y(-1.35),
    ).shift(2.29 * RIGHT)
    return chords, dots, words


def scatter_logo():
    """The three rain strokes and dot from the experiment's wordmark."""
    strokes = VGroup()
    for x, y, length in [(-0.42, 0, 0.55), (-0.22, -0.36, 0.94), (0.18, -0.36, 0.59)]:
        start = x * RIGHT + y * UP
        strokes.add(Line(start, start + length * np.array([0.5, 0.86, 0]),
                         color=BLUE_B, stroke_width=5))
    strokes.add(Dot(0.07 * RIGHT + 0.51 * DOWN, radius=0.084, color=GOLD))
    return VGroup(strokes, lettering("Scatter", 0.84)).arrange(RIGHT, buff=0.28)


def rain():
    """Brief imagined rain. Only the later tap markers use recorded positions."""
    rng = np.random.default_rng(2731)
    streaks = []
    for _ in range(62):
        x = rng.uniform(-1.71, 2.52)
        y = rng.uniform(-0.20, 2.55)
        start = LEFT_PANE + x * RIGHT + y * UP
        end = start + min(y + 2.56, rng.uniform(1.7, 4.4)) * (DOWN + 0.18 * LEFT)
        line = Line(start, end, color=BLUE_B, stroke_width=rng.uniform(1.6, 3.0))
        line.set_opacity(rng.uniform(0.58, 0.98))
        streaks.append(ShowPassingFlash(line, time_width=0.16, rate_func=linear))
    return LaggedStart(*streaks, lag_ratio=0.057)


def condition_label(mode, centre):
    """Pair the colours with the same open and crossed-out eyes as Scatter."""
    eye = VGroup(
        ArcBetweenPoints(0.42 * LEFT, 0.42 * RIGHT, angle=1.95),
        ArcBetweenPoints(0.42 * LEFT, 0.42 * RIGHT, angle=-1.95),
        Circle(radius=0.105, color=WHITE),
    ).set_stroke(width=2.6)
    if mode == "hidden":
        slash = Line(0.35 * (LEFT + UP), 0.35 * (RIGHT + DOWN), stroke_width=3)
        eye.add(slash.copy().set_stroke(BLACK, 9), slash)
    label = lettering("Dots " + mode, 0.49).set_color(COLOURS[mode])
    return VGroup(eye, label).arrange(RIGHT, buff=0.24).move_to(centre + 3.25 * UP)


def progress(centre, number):
    label = lettering(f"Round {number}", 0.32)
    ticks = VGroup(*(Line(0.062 * LEFT, 0.062 * RIGHT, stroke_width=4.5)
                     for _ in range(20))).arrange(RIGHT, buff=0.046).set_opacity(0.25)
    return VGroup(label, ticks).arrange(RIGHT, buff=0.28).move_to(centre + 3.24 * DOWN)


def touch_rings(colour):
    outer = Circle(radius=0.25, color=colour, stroke_width=3)
    inner = Circle(radius=0.085, color=WHITE, stroke_width=2.8)
    return VGroup(outer, inner).set_opacity(0).set_z_index(3)


def play_taps(dots, positions, meters):
    """Synchronise two recorded orders. The CSVs contain no timing information."""
    rings = VGroup(touch_rings(BLUE_B), touch_rings(GOLD))
    display = VGroup(dots, rings, meters)

    def update(group, t):
        # Begin slowly and pick up speed. No dot is left behind on the hidden side.
        step = 20 * (0.52 * t + 0.48 * t * t)
        i = min(int(step), 19)
        u = step - i
        for j, dot in enumerate(group[0]):
            dot.set_opacity(float(j <= i))
        for side, colour in enumerate((BLUE_B, GOLD)):
            outer, inner = group[1][side]
            outer.move_to(positions[side, i])
            inner.move_to(positions[side, i])
            outer.width = 0.22 + 0.53 * u
            outer.set_stroke(opacity=1 - u ** 2)
            inner.set_stroke(opacity=max(0, 1 - 1.15 * u))
            for j, tick in enumerate(group[2][side][1]):
                tick.set_stroke(colour if j <= i else WHITE, opacity=1 if j <= i else 0.25)

    return UpdateFromAlphaFunc(display, update, rate_func=linear)


def tap_cloud(points):
    """Batch one session into a single path to keep the full dataset fast to draw."""
    circle = Dot(radius=0.017).points
    centres = LEFT_PANE + SIDE * points.reshape(-1, 3)
    cloud = VMobject(stroke_width=0, fill_color=BLUE_B, fill_opacity=0.66)
    cloud.set_points((circle + centres[:, None, :]).reshape(-1, 3))
    return cloud


class ScatterExperiment(Scene):
    def construct(self):
        self.camera.background_color = BLACK
        modes, sessions = read_study()
        rounds = sessions[0]
        frame, setup = self.window(LEFT_PANE + SIDE * rounds[0, 0])
        pair = self.comparison(frame, setup, rounds[:2])
        cards, caption = self.rounds(pair, modes, rounds)
        self.study(cards, caption, sessions)

    def window(self, position):
        # 0:25–0:32.6  Turn the title into the window from the prompt.
        chords, drops, words = title_art()
        self.add(chords, drops, words)
        frame = pane(LEFT_PANE)
        logo = scatter_logo().move_to(3.06 * RIGHT + 1.46 * UP)
        prompt = VGroup(
            lettering("Imagine raindrops landing", 0.45),
            lettering("_at random_ on a square window.", 0.45),
        ).arrange(DOWN, buff=0.24).move_to(3.06 * RIGHT + 0.43 * DOWN)
        self.play(
            FadeOut(words, shift=0.28 * UP, run_time=0.72),
            LaggedStart(*(Uncreate(layer) for layer in reversed(chords)), lag_ratio=0.04),
            LaggedStart(*(FadeOut(d, shift=1.6 * DOWN + 0.34 * LEFT)
                          for d in sorted(drops, key=lambda d: d.get_y())), lag_ratio=0.055),
            Succession(Wait(0.46), Create(frame, run_time=0.94)),
            run_time=1.4,
        )
        self.play(
            rain(), Succession(Write(logo, run_time=1.0),
                               FadeIn(prompt, shift=0.16 * UP, run_time=0.7), Wait(1.3)),
            run_time=3,
        )

        # Project the first real tap onto the two edges of the unit square.
        first = Dot(position, radius=RADIUS).set_z_index(2)
        top = np.array([position[0], SIDE / 2, 0])
        left = np.array([LEFT_PANE[0] - SIDE / 2, position[1], 0])
        guides = VGroup(
            DashedLine(position, top, dash_length=0.085, color=BLUE_B, stroke_width=2),
            DashedLine(position, left, dash_length=0.085, color=GOLD, stroke_width=2),
        )
        labels = VGroup(
            lettering("$x_1$", 0.36).set_color(BLUE_B).next_to(top, UP, buff=0.18),
            lettering("$y_1$", 0.39).set_color(GOLD).next_to(left, LEFT, buff=0.18),
        )
        instruction = lettering("Tap where each drop lands.", 0.48).move_to(3.06 * RIGHT)
        formula = lettering("$X_1 = (x_1, y_1) in [0,1]^2$", 0.58)
        formula.move_to(3.06 * RIGHT + 1.24 * DOWN)
        formula[4:6].set_color(BLUE_B)
        formula[7:9].set_color(GOLD)
        self.play(FadeOut(prompt), GrowFromCenter(first),
                  ShowPassingFlash(Circle(radius=0.19, color=BLUE_B).move_to(first),
                                   time_width=0.85), run_time=0.5)
        self.play(Create(guides), Write(instruction), run_time=0.8)
        self.play(FadeIn(labels), Write(formula), run_time=0.9)
        self.wait(1)
        return frame, VGroup(first, labels, guides, logo, instruction, formula)

    def comparison(self, frame, setup, rounds):
        # 0:32.6–0:43.7  Play the two rounds, then uncover the saved hidden taps.
        centres = [LEFT_PANE, RIGHT_PANE]
        frames = [frame, pane(RIGHT_PANE)]
        labels = VGroup(condition_label("visible", LEFT_PANE),
                        condition_label("hidden", RIGHT_PANE))
        meters = VGroup(*(progress(p, i + 1) for i, p in enumerate(centres)))
        positions = SIDE * rounds + np.array(centres)[:, None, :]
        visible, hidden = [VGroup(*(Dot(p, radius=RADIUS) for p in row)) for row in positions]
        self.play(FadeOut(setup), Create(frames[1]), FadeIn(labels), FadeIn(meters),
                  run_time=1)
        self.play(play_taps(visible, positions, meters), run_time=7.6)
        self.wait(0.5)
        caption = lettering("$20$ taps recorded in each round", 0.43).set_y(-3.24)
        self.play(
            Succession(FadeOut(meters, run_time=0.35),
                       FadeIn(caption, shift=0.11 * UP, run_time=0.65)),
            LaggedStart(*(GrowFromCenter(d) for d in hidden), lag_ratio=0.09),
            run_time=1,
        )
        self.wait(1)
        return [VGroup(frame, visible), VGroup(frames[1], hidden)], VGroup(labels, caption)

    def rounds(self, comparison, modes, points):
        # 0:43.7–0:48.8  Group by condition, then put the rounds in their real order.
        pair, old_labels = comparison
        cards = list(pair)
        for row in points[2:]:
            dots = VGroup(*(Dot(SIDE * p, radius=RADIUS) for p in row))
            cards.append(VGroup(pane(np.zeros(3)), dots))
        grouped = sorted(range(8), key=lambda i: modes[i] == "hidden")

        def slot(i, separate=False):
            extra = (0.19 if i > 3 else -0.19) if separate else 0
            return ((i - 3.5) * 1.60 + extra) * RIGHT

        heading = VGroup(
            lettering("$4$ visible", 0.58).set_color(BLUE_B),
            lettering("$+$", 0.40),
            lettering("$4$ hidden", 0.58).set_color(GOLD),
        ).arrange(RIGHT, buff=0.39).set_y(2.08)
        caption = lettering("$8$ rounds in random order", 0.48).set_y(-1.98)
        targets = []
        for i, card in enumerate(cards):
            colour = COLOURS[modes[i]]
            target = card.copy().scale(1.36 / SIDE).move_to(slot(grouped.index(i), True))
            target[0].set_stroke(colour, 2.25)
            for dot in target[1]:
                dot.scale(1.58)
            targets.append(target)
        self.play(
            FadeOut(old_labels, run_time=0.45),
            *(card.animate(run_time=1.2).become(target) for card, target in zip(pair, targets)),
            Succession(Wait(0.6), Write(heading, run_time=0.6), run_time=1.2),
        )
        self.play(LaggedStart(*(FadeIn(t, scale=0.65) for t in targets[2:]),
                              lag_ratio=0.15), run_time=0.8)
        cards = [*pair, *targets[2:]]
        self.wait(0.5)
        moves = []
        for i, card in enumerate(cards):
            start = card.get_center()
            # The two colours travel on opposite sides so the rounds stay legible.
            lift = 1.42 * (UP if modes[i] == "visible" else DOWN)
            if grouped.index(i) == i:
                lift = np.zeros(3)
            end = slot(i)
            path = CubicBezier(start, start + lift, end + lift, end)
            moves.append(MoveAlongPath(card, path))
        self.play(*moves, heading.animate.shift(0.36 * UP),
                  Write(caption.shift(0.42 * DOWN)), run_time=1.5)
        self.wait(1.1)
        return cards, VGroup(heading, caption)

    def study(self, cards, caption, sessions):
        # 0:48.8–0:55  Overlay all the recorded taps and count sessions as they arrive.
        frame = pane(LEFT_PANE)
        clouds = VGroup(*(tap_cloud(session) for session in sessions))
        centre = 3.12 * RIGHT
        digits = lettering("$0123456789$", 0.65)
        comma = lettering("$,$", 0.24)
        session = lettering("session", 0.43)
        plural = lettering("sessions", 0.43)
        taps = lettering("taps", 0.47)
        factors = VGroup(
            lettering("$times 8$ rounds", 0.45),
            lettering("$times 20$ taps", 0.45),
        ).arrange(DOWN, buff=0.32).move_to(centre + 0.33 * UP)
        rule = Line(2.56 * LEFT, 2.56 * RIGHT, color=GREY_B, stroke_width=1.8)
        rule.move_to(centre + 0.74 * DOWN)

        def number(n, word, y, colour):
            glyphs = VGroup(*(comma.copy() if c == "," else digits[int(c)].copy()
                              for c in f"{n:,}")).arrange(RIGHT, buff=0.065, aligned_edge=DOWN)
            for c, glyph in zip(f"{n:,}", glyphs):
                if c == ",":
                    glyph.shift(0.13 * DOWN)
            glyphs.set_color(colour)
            row = VGroup(glyphs, word.copy()).arrange(RIGHT, buff=0.24).move_to(centre + y * UP)
            # Two fixed outlines let the number change length without leaving old digits.
            return VGroup(*(VMobject(stroke_width=0, fill_opacity=1, fill_color=c)
                            .set_points(part.get_all_points())
                            for part, c in zip(row, [colour, WHITE])))

        def totals(n):
            return VGroup(number(n, session if n == 1 else plural, 1.84, WHITE),
                          number(160 * n, taps, -1.66, BLUE_B))

        counter = totals(1)
        self.play(
            FadeOut(caption, run_time=0.4),
            *(card.animate(run_time=0.8).move_to(LEFT_PANE)
              for card in cards),
        )
        self.play(
            FadeOut(VGroup(*cards), scale=SIDE / 1.36),
            FadeIn(VGroup(frame, clouds[0]), scale=1.36 / SIDE),
            FadeIn(counter), FadeIn(factors), Create(rule), run_time=0.5,
        )
        self.wait(0.6)
        for cloud in clouds[1:]:
            cloud.set_fill(opacity=0)

        def accumulate(group, t):
            n = 1 + round((len(sessions) - 1) * t)
            for i, cloud in enumerate(group[0]):
                cloud.set_fill(opacity=0.66 if i < n else 0)
            group[1].become(totals(n))

        self.play(UpdateFromAlphaFunc(VGroup(clouds, counter), accumulate), run_time=2.5)
        self.wait(1.8)
