"""Section 4, The expected step (1:25–2:25). Run ./Render.command 4 in video/."""

from itertools import combinations
from math import comb
import random

import numpy as np
from manim import (
    BLACK, BLUE_B, DOWN, GREY_B, LEFT, PI, RIGHT, UP, WHITE,
    Create, DashedLine, Dot, FadeIn, FadeOut, LaggedStart, Line,
    ReplacementTransform, RoundedRectangle, Scene, ShowPassingFlash,
    Succession, Transform, TransformFromCopy, VGroup, Wait, Write, linear,
)

from section_01 import GOLD, SIDE, draw_path, path_orders
from section_02 import LEFT_PANE, RIGHT_PANE, pane, read_study
from section_03 import dots_at, label, nearest_neighbours


def step_lengths(points, order):
    return np.linalg.norm(np.diff(points[order], axis=0), axis=1)


def pair_lengths(points):
    """One distance per unordered pair, including zero for coincident taps."""
    return {(i, j): np.linalg.norm(points[i] - points[j])
            for i, j in combinations(range(len(points)), 2)}


def path(dots, order, colour):
    return draw_path(dots, order, colour)[0]


def row(*items, centre, gap=0.16):
    return VGroup(*items).arrange(RIGHT, buff=gap).move_to(centre)


class ExpectedStep(Scene):
    def construct(self):
        self.camera.background_color = BLACK
        _, study = read_study()
        points = study[0, 0]  # The same 20 taps used at the end of section 3.
        lengths = step_lengths(points, list(range(20)))
        pairs = pair_lengths(points)
        dots = dots_at(points)
        frame = pane(LEFT_PANE)

        recorded = self.question(frame, dots, points)
        selection = self.measure_steps(frame, dots, lengths, recorded)
        ordering = self.count_orders(dots, selection)
        chords, formula = self.average_pairs(frame, dots, points, pairs, ordering)
        self.compare(frame, dots, chords, formula, pairs, lengths.mean())

    def question(self, frame, dots, points):
        # 1:25–1:31. Rebuild the previous frame in vectors, then try other paths.
        shuffled, recorded = path_orders()
        other = dots_at(points, RIGHT_PANE)
        second_frame = pane(RIGHT_PANE)
        original = path(dots, recorded, BLUE_B)
        trial = path(other, shuffled, GOLD)
        spacing = nearest_neighbours(points)[1].mean()
        titles, scores, steps = VGroup(), VGroup(), VGroup()
        for centre, title, order, colour in (
            (LEFT_PANE, "Recorded", recorded, BLUE_B),
            (RIGHT_PANE, "Shuffled", shuffled, GOLD),
        ):
            titles.add(label(title + " order", 0.53, centre + 3.29 * UP, colour))
            scores.add(label(f"$D = {spacing:.4f}$", 0.34, centre + 3.01 * DOWN))
            mean = step_lengths(points, order).mean()
            steps.add(label(f"Mean step $= {mean:.4f}$", 0.38,
                            centre + 3.56 * DOWN, colour))
        self.add(frame, second_frame, original, trial, dots, other, titles, scores, steps)
        self.wait(0.4)
        rng = random.Random(273104)
        for _ in range(3):
            order = rng.sample(recorded, 20)
            mean = step_lengths(points, order).mean()
            value = label(f"Mean step $= {mean:.4f}$", 0.38,
                          RIGHT_PANE + 3.56 * DOWN, GOLD)
            # Only the connections move. The tap locations never change.
            self.play(Transform(trial, path(other, order, GOLD)),
                      Transform(steps[1], value), run_time=0.5)
            self.wait(0.2)

        heading = label("All possible orders", 0.60, RIGHT_PANE + 2.19 * UP)
        factorial = label("$20!$", 1.13, RIGHT_PANE + 0.63 * UP, GOLD)
        size = label("$approx 2.43 times 10^18$", 0.61, RIGHT_PANE + 0.64 * DOWN)
        question = label("$bb(E)[T] = ?$", 0.63, RIGHT_PANE + 2.13 * DOWN, GOLD)
        self.play(FadeOut(VGroup(second_frame, trial, other, titles, scores, steps)),
                  run_time=0.5)
        self.play(Write(heading), Write(factorial), run_time=0.9)
        self.play(Write(size), run_time=0.7)
        self.play(Write(question), run_time=0.7)
        self.wait(0.7)
        return original, VGroup(heading, factorial, size, question)

    def measure_steps(self, frame, dots, lengths, opening):
        # 1:31–1:38. Lift the 19 segments out of the path without changing their lengths.
        original, previous = opening
        edges = VGroup(*(Line(a.get_center(), b.get_center(), color=BLUE_B,
                              stroke_width=3.8) for a, b in zip(dots, dots[1:])))
        title = label("$20$ dots $arrow.r 19$ steps", 0.58, RIGHT_PANE + 2.56 * UP)
        foot = RIGHT_PANE + 1.32 * DOWN
        base = Line(foot + 2.73 * LEFT, foot + 2.73 * RIGHT, color=GREY_B, stroke_width=1.8)
        bars = VGroup()
        for i, length in enumerate(lengths):
            start = foot + (i - 9) * 0.275 * RIGHT
            bars.add(Line(start, start + length * SIDE * UP, color=BLUE_B, stroke_width=8))
        mean_line = DashedLine(base.get_start(), base.get_end(), color=WHITE,
                               dash_length=0.085, stroke_width=2.6).shift(lengths.mean() * SIDE * UP)
        mean = label(f"$T = 1/19 sum_(k=1)^19 ell_k = {lengths.mean():.4f}$",
                     1.28, RIGHT_PANE + 2.44 * DOWN)
        mean[0].set_color(BLUE_B)
        mean[-6:].set_color(BLUE_B)
        self.play(FadeOut(previous), original.animate.set_stroke(opacity=0.23), run_time=0.6)
        self.play(Write(title), Create(base),
                  LaggedStart(*(Create(edge) for edge in edges), lag_ratio=0.42), run_time=1.4)
        self.remove(original)
        self.play(LaggedStart(*(TransformFromCopy(edge, bar)
                                for edge, bar in zip(edges, bars)), lag_ratio=0.16),
                  run_time=1.7)
        self.play(Create(mean_line), Write(mean), run_time=1.3)
        self.wait(1.1)
        # Name two taps to follow as the dots move from the square into a sequence.
        tags = VGroup(*(label(letter, 0.38, dot.get_center() + 0.43 * UP, colour)
                        for letter, dot, colour in zip(("$A$", "$B$"), dots, (BLUE_B, GOLD))))
        self.play(FadeOut(VGroup(edges[1:], base, bars, mean_line, mean, title)),
                  dots[0].animate.scale(1.7).set_color(BLUE_B),
                  dots[1].animate.scale(1.7).set_color(GOLD),
                  edges[0].animate.set_stroke(WHITE, 3), FadeIn(tags), run_time=0.9)
        return VGroup(frame, tags, edges[0])

    def count_orders(self, dots, selection):
        # 1:38–1:45. Turn the square into an ordering and bring A and B together.
        question = label("When does this step count?", 0.69, 2.82 * UP, max_width=12)
        self.play(Write(question), run_time=1.0)
        self.wait(0.6)

        def slot(index):
            return (index - 9.5) * 0.635 * RIGHT + 1.22 * UP

        def marker(letter, colour, pos):
            return VGroup(Dot(pos, radius=0.252, color=colour),
                          label(letter, 0.297, pos, BLACK)).set_z_index(4)

        left = marker("$A$", BLUE_B, slot(4))
        right = marker("$B$", GOLD, slot(15))
        singles = dots[2:]
        places = [i for i in range(20) if i not in (4, 15)]
        self.play(FadeOut(selection),
                  ReplacementTransform(dots[0], left), ReplacementTransform(dots[1], right),
                  *(p.animate.scale(1.72).move_to(slot(i)) for p, i in zip(singles, places)),
                  run_time=1.5)
        self.wait(0.5)
        self.play(right.animate(path_arc=-PI / 3).move_to(slot(5)),
                  *(p.animate.shift(0.635 * RIGHT) for p in singles[4:14]), run_time=1.3)
        outline = RoundedRectangle(width=1.40, height=0.79, corner_radius=0.17,
                                   stroke_width=2.4).move_to(slot(4.5))
        self.play(Create(outline), run_time=0.7)
        self.wait(1.4)

        # 1:45–1:50. Move the pair as one of nineteen objects.
        objects = label("18 single dots $+$ 1 block $=$ 19 objects", 0.54, 0.25 * DOWN,
                        max_width=12)
        arrangements = label("$19!$", 0.79, 1.80 * DOWN, GOLD)
        self.play(Write(objects), run_time=1.2)
        block = VGroup(outline, left, right)
        self.play(block.animate(path_arc=-PI / 3).move_to(slot(13.5)),
                  *(p.animate(path_arc=PI / 3).shift(1.27 * LEFT) for p in singles[4:13]),
                  Write(arrangements), run_time=1.4)
        self.wait(0.4)
        self.play(block.animate(path_arc=PI / 3).move_to(slot(9.5)),
                  *(p.animate(path_arc=-PI / 3).shift(1.27 * RIGHT) for p in singles[9:13]),
                  run_time=1.2)
        self.wait(0.8)

        # 1:50–1:53. Reversing the block gives the second possible orientation.
        orientations = label("Two ways round", 0.58, 0.25 * DOWN)
        twice = label("$2 times$", 0.57, 1.80 * DOWN, BLUE_B)
        product = row(twice, arrangements.copy(), centre=1.80 * DOWN)
        self.play(FadeOut(objects), FadeIn(orientations), run_time=0.6)
        self.play(left.animate(path_arc=PI).move_to(slot(10)),
                  right.animate(path_arc=PI).move_to(slot(9)),
                  arrangements.animate.move_to(product[1]), Write(twice), run_time=1.1)
        self.wait(0.5)
        self.play(left.animate(path_arc=PI).move_to(slot(9)),
                  right.animate(path_arc=PI).move_to(slot(10)), run_time=0.8)

        # 1:53–2:00. Divide the favourable orders by all equally likely orders.
        uniform = label("Uniformly random order", 0.64, 2.82 * UP, max_width=12)
        event = label("$P(\"A and B adjacent\") =$", 0.59, 1.1 * DOWN, max_width=6.9)
        fraction = label("$ (2 times 19!)/(20!) $", 1.44, 1.1 * DOWN)
        fraction[:2].set_color(BLUE_B)
        fraction[2:5].set_color(GOLD)
        equal = label("$=$", 0.25, 1.1 * DOWN)
        tenth = label("$1/10$", 1.27, 1.1 * DOWN, GOLD)
        row(event, fraction, equal, tenth, centre=1.13 * DOWN, gap=0.30)
        self.play(FadeOut(orientations), FadeOut(question), FadeIn(uniform),
                  ReplacementTransform(VGroup(twice, arrangements), fraction[:5]),
                  run_time=1.0)
        self.play(Write(event), Write(fraction[5:]), run_time=1.2)
        self.wait(0.8)
        reduction = label("$= 2/20$", 1.12, 2.70 * DOWN, BLUE_B).set_x(fraction.get_x())
        self.play(Write(reduction), run_time=0.8)
        self.wait(0.6)
        self.play(ReplacementTransform(reduction, VGroup(equal, tenth)), run_time=0.9)
        self.wait(1.7)
        return singles, left, right, VGroup(uniform, outline, event, fraction, equal), tenth

    def average_pairs(self, *args):
        return None, None

    def compare(self, *args):
        pass
