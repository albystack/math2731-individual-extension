"""Section 5, Testing the order (2:25–3:05). Run ./Render.command 5 in video/."""

from pathlib import Path

import numpy as np
from manim import (
    BLACK, BLUE_B, DOWN, GREY_B, LEFT, ORIGIN, RIGHT, UP, WHITE,
    Create, DashedLine, Dot, FadeIn, FadeOut, GrowFromCenter,
    LaggedStart, Line, Rectangle, Scene, Square,
    UpdateFromAlphaFunc, VGroup, Write, linear,
)

from section_01 import GOLD
from section_03 import label, previous_frame
from section_04 import pair_lengths, path, step_lengths


DATA = Path(__file__).resolve().parent / "media" / "permutations"
FLOOR = 1.47 * DOWN
WIDTH = 12.1


def read_results():
    """Read the seeded simulations exported by section_05.R."""
    def read(name):
        return np.loadtxt(DATA / f"{name}.csv", delimiter=",", skiprows=1)

    rounds, observed, extreme, p = read("test")
    simulations = read("simulations")
    sessions = read("sessions")
    examples = read("examples").reshape(3, 20, 5)
    if (rounds != 8 * len(sessions) or not np.isclose(sessions.mean(), observed)
            or np.sum(abs(simulations) >= abs(observed) - 1e-12) != extreme
            or not np.isclose((extreme + 1) / (len(simulations) + 1), p)):
        raise ValueError("Inconsistent results. Run ./Render.command 5 again.")
    return examples, sessions, simulations, observed, int(extreme), p


def midway(text, height, y, colour=WHITE):
    return label(text, height, y * UP, colour, max_width=12.8)


def round_view(data, x, index):
    """Show the original taps and the first three permutations of this round."""
    centre = x * RIGHT + 0.59 * UP
    box = Square(side_length=3.09, color=GREY_B, stroke_width=1.7).move_to(centre)
    xy = data[:, :2]
    positions = np.column_stack((xy[:, 0] - 0.5, 0.5 - xy[:, 1], np.zeros(20)))
    dots = VGroup(*(Dot(centre + 3.09 * point, radius=0.047) for point in positions))
    dots.set_z_index(3)
    expected = np.mean(list(pair_lengths(xy).values()))
    orders = [np.arange(20), *(data[:, 2:].T.astype(int) - 1)]
    routes, gaps = [], []
    for i, order in enumerate(orders):
        colour = GOLD if i else BLUE_B
        gap = step_lengths(xy, order).mean() - expected
        routes.append(path(dots, order, colour).set_stroke(width=2.5))
        gaps.append(label(f"$G_{index} = {gap:+.4f}$", 0.34,
                          centre + 2.06 * DOWN, colour))
    return VGroup(box, dots), routes, gaps


def tick_labels(span, tick, places):
    marks = VGroup()
    for i in range(-2, 3):
        value = i * tick
        foot = FLOOR + RIGHT * WIDTH * value / (2 * span)
        number = f"{value:.{places}f}" if i else "0"
        marks.add(Line(foot, foot + 0.12 * DOWN, color=GREY_B, stroke_width=1.8),
                  label(f"${number}$", 0.29, foot + 0.43 * DOWN))
    return marks


def session_plot(sessions):
    """The final frame of section 5 is also the starting point of section 6."""
    heading = midway("Did everyone take shorter steps?", 0.64, 3.05)
    negative = int((sessions < 0).sum())
    score = midway(f"{negative} of {len(sessions)} sessions below zero", 0.54, -2.79)
    low = np.floor(min(-0.05, sessions.min()) * 20) / 20
    high = np.ceil(max(0.05, sessions.max()) * 20) / 20

    def at(x):
        return 11.5 * ((x - low) / (high - low) - 0.5) * RIGHT + 0.94 * DOWN

    axis = VGroup(Line(at(low), at(high), stroke_width=2))
    for x in np.arange(np.ceil(low * 10), np.floor(high * 10) + 1) / 10:
        text = f"{x:.1f}" if x else "0"
        axis.add(Line(at(x), at(x) + 0.10 * DOWN, stroke_width=2),
                 label(f"${text}$", 0.31, at(x) + 0.44 * DOWN))
    zero = DashedLine(at(0), at(0) + 2.95 * UP, color=GREY_B, stroke_width=2)
    left = label("Shorter", 0.47, at(low / 2) + 2.97 * UP, BLUE_B)
    right = label("Longer", 0.47, at(high / 2) + 2.97 * UP, GOLD)

    # Keep each x-coordinate exact. Stack only when two markers would overlap.
    dots = VGroup()
    for gap in sorted(sessions):
        pos = at(gap) + 0.19 * UP
        while any(np.linalg.norm(d.get_center() - pos) < 0.21 for d in dots):
            pos += 0.22 * UP
        colour = BLUE_B if gap < 0 else GOLD if gap > 0 else WHITE
        dots.add(Dot(pos, radius=0.094, color=colour))

    return heading, score, axis, zero, left, right, dots


class PermutationTest(Scene):
    def construct(self):
        self.camera.background_color = BLACK
        examples, sessions, sims, observed, extreme, p = read_results()
        self.shuffle(examples, len(sessions), observed, sims)
        chart = self.histogram(sims)
        self.test(chart, sims, observed, extreme, p)
        self.by_session(sessions)

    def shuffle(self, examples, n, observed, sims):
        # 2:25–2:31.5. From the example gap to the mean across all rounds.
        views = [round_view(data, x, i) for i, (data, x) in
                 enumerate(zip(examples, (-4.52, -0.36, 3.80)), start=1)]
        boards = VGroup(*(v[0] for v in views))
        routes = [VGroup(*(v[1][k] for v in views)) for k in range(4)]
        gaps = [VGroup(*(v[2][k] for v in views)) for k in range(4)]
        more = label("$dots.h.c$", 0.12, 6.21 * RIGHT + 0.59 * UP)
        heading = midway(f"{n} sessions $times$ 8 rounds", 0.65, 3.16)
        mean = midway(f'$ overline(G)_"obs" = 1/{8*n} sum_(r=1)^({8*n}) G_r = {observed:.4f} $',
                      1.25, -2.73)
        mean[-7:].set_color(BLUE_B)
        still = previous_frame("ExpectedStep.mp4")
        if still is not None:
            self.add(still)
            self.play(FadeOut(still), FadeIn(boards), run_time=0.9)
        else:
            self.play(FadeIn(boards), run_time=0.9)
        self.play(Write(heading), FadeIn(more),
                  LaggedStart(*(Create(route, rate_func=linear) for route in routes[0]),
                              lag_ratio=0.22), run_time=1.7)
        self.play(FadeIn(gaps[0]), run_time=0.6)
        self.play(Write(mean), run_time=1.7)
        self.wait(1.6)

        # 2:31.5–2:39. The three windows are a sample. Each mean uses every round.
        task = midway("Shuffle within each round", 0.61, 3.16)
        self.play(FadeOut(heading), FadeOut(mean), FadeOut(routes[0]), FadeOut(gaps[0]),
                  run_time=0.5)
        self.play(Write(task), run_time=0.8)
        for i, (draw, hold) in enumerate([(1.0, 1.2), (0.7, 0.6), (0.5, 0.4)], start=1):
            score = midway(f'Simulation {i} $quad overline(G)_{i} = {sims[i-1]:+.5f}$',
                           0.56, -2.73)
            score[-8:].set_color(GOLD)
            self.play(*(Create(line, rate_func=linear) for line in routes[i]),
                      run_time=draw)
            self.play(FadeIn(gaps[i]), FadeIn(score), run_time=0.3)
            self.wait(hold)
            departing = VGroup(routes[i], gaps[i], score)
            if i == 3:
                departing.add(task, boards, more)
            self.play(FadeOut(departing), run_time=0.3)

    def histogram(self, sims):
        # 2:39–2:47.5. Grow the histogram in the actual order of the R simulations.
        tick = np.ceil(np.max(abs(sims)) * 1000 / 2) / 1000
        span = 2.2 * tick
        bins = 55
        indices = np.floor((sims + span) * bins / (2 * span)).astype(int)
        max_count = np.bincount(indices).max()
        unit = 3.63 / max_count
        width = WIDTH / bins
        axis = Line(FLOOR + WIDTH / 2 * LEFT, FLOOR + WIDTH / 2 * RIGHT,
                    stroke_width=2.3).set_z_index(2)
        ticks = tick_labels(span, tick, 3)
        caption = midway("Mean gap under random ordering", 0.48, -2.94)
        scale = VGroup()
        for y in range(100, max_count + 1, 100):
            start = axis.get_start() + y * unit * UP
            scale.add(Line(start, start + WIDTH * RIGHT, color=GREY_B,
                           stroke_width=1, stroke_opacity=0.25),
                      label(f"${y}$", 0.23, start + 0.52 * LEFT, GREY_B))
        bars = VGroup()
        for j in range(bins):
            foot = FLOOR + (j - bins // 2) * width * RIGHT
            bars.add(Rectangle(width=0.93 * width, height=unit, stroke_width=0,
                               fill_color=GOLD, fill_opacity=0).move_to(foot, aligned_edge=DOWN))

        # Typeset the digits once. The displayed count and bin heights share one clock.
        digits = label("$0123456789,$", 0.68, ORIGIN, GOLD)
        words = label("simulated means", 0.59, 1.26 * RIGHT + 3.12 * UP)
        slots = VGroup(*(digits[0].copy() for _ in range(5)))
        panel = VGroup(bars, slots)

        def update(group, alpha):
            k = 3 + round((len(sims) - 3) * alpha ** 2)
            counts = np.bincount(indices[:k], minlength=bins)
            for bar, count in zip(group[0], counts):
                bar.stretch_to_fit_height(max(1, count) * unit, about_edge=DOWN)
                bar.set_fill(opacity=0.86 if count else 0)
            x = words.get_left()[0] - 0.51
            for glyph, char in zip(group[1], f"{k:5,}"[::-1]):
                if char == " ":
                    glyph.set_opacity(0)
                    continue
                comma = char == ","
                glyph.become(digits[10 if comma else int(char)].copy())
                glyph.move_to(x * RIGHT + (2.86 if comma else 3.12) * UP)
                x -= (0.25 if comma else 0.38)

        update(panel, 0)
        marks = VGroup(*(Dot(FLOOR + value * WIDTH / (2 * span) * RIGHT, radius=0.086,
                             color=GOLD).set_z_index(3) for value in sims[:3]))
        self.play(Create(axis), FadeIn(ticks), FadeIn(caption), run_time=0.7)
        self.play(LaggedStart(*(GrowFromCenter(m) for m in marks), lag_ratio=0.6),
                  FadeIn(words), FadeIn(slots), run_time=0.8)
        self.wait(0.4)
        self.play(FadeOut(marks), FadeIn(scale), run_time=0.4)
        self.play(UpdateFromAlphaFunc(panel, update, rate_func=linear), run_time=4.7)
        self.wait(1.5)
        return axis, ticks, scale, bars, VGroup(slots, words), caption, span

    def test(self, chart, sims, observed, extreme, p):
        # 2:47.5–2:55. Zoom out on the same histogram. Keep all the data on one scale.
        axis, ticks, scale, bars, counter, caption, span = chart
        tick = max(0.05, np.ceil(abs(observed) * 10) / 20)
        extent = 2.4 * tick
        wide_ticks = tick_labels(extent, tick, 2)
        self.play(FadeOut(ticks), FadeOut(scale), run_time=0.4)
        self.play(bars.animate.stretch(span / extent, 0, about_point=FLOOR), run_time=1.6)
        self.play(FadeIn(wide_ticks), run_time=0.4)

        def threshold(x, name, solid):
            start = FLOOR + x * WIDTH / (2 * extent) * RIGHT
            end = start + 2.68 * UP
            if solid:
                line = Line(start, end, color=BLUE_B, stroke_width=4.2)
            else:
                line = DashedLine(start, end, dash_length=0.12, color=BLUE_B, stroke_width=3)
            title = label(name, 0.42, end + 0.96 * UP, BLUE_B)
            number = label(f"${x:+.4f}$", 0.40, end + 0.37 * UP, BLUE_B)
            return line, VGroup(title, number)

        actual, name = threshold(observed, "Observed", True)
        mirror, other = threshold(-observed, "Opposite tail", False)
        self.play(Create(actual), FadeIn(name), run_time=0.9)
        self.wait(0.6)
        self.play(Create(mirror), FadeIn(other), run_time=0.8)
        tail_width = WIDTH / 2 * (1 - abs(observed) / extent)
        tails = VGroup(*(Rectangle(width=tail_width, height=2.68, fill_color=BLUE_B,
                                   fill_opacity=0.18, stroke_width=0).move_to(
            FLOOR + 1.34 * UP + side * (WIDTH - tail_width) / 2) for side in (LEFT, RIGHT)))
        result = midway(f"{extreme:,} of {len(sims):,} in either tail", 0.55, -2.98)
        self.play(FadeIn(tails), FadeOut(caption), run_time=0.5)
        self.play(Write(result), run_time=0.9)
        self.wait(1.4)

        # 2:55–3:00. Include the observed ordering once, just as in the R test.
        picture = VGroup(axis, wide_ticks, bars, counter, actual, name, mirror, other, tails)
        formula = midway(f'$ p_"MC" = ({extreme} + 1)/({len(sims)} + 1) = {p:.4f} $',
                         1.50, -2.59)
        formula[-6:].set_color(GOLD)
        self.play(FadeOut(result), picture.animate.scale(0.85).shift(0.40 * UP), run_time=0.7)
        self.play(Write(formula), run_time=1.4)
        self.wait(2.3)
        self.play(FadeOut(VGroup(picture, formula)), run_time=0.6)

    def by_session(self, sessions):
        # 3:00–3:05. Each point now represents one session, averaged over eight rounds.
        heading, score, axis, zero, left, right, dots = session_plot(sessions)
        self.play(Write(heading), Create(axis), Create(zero), run_time=1.0)
        self.play(FadeIn(left), FadeIn(right),
                  LaggedStart(*(GrowFromCenter(dot) for dot in dots), lag_ratio=0.052),
                  run_time=1.5)
        self.play(Write(score), run_time=0.9)
        self.wait(1.6)
