"""Section 4, The expected step (1:25–2:25). Run ./Render.command 4 in video/."""

from itertools import combinations
import random

import numpy as np
from manim import (
    BLACK, BLUE_B, DOWN, GREY_B, LEFT, PI, RIGHT, UP, WHITE,
    Create, DashedLine, Dot, FadeIn, FadeOut, LaggedStart, Line,
    ReplacementTransform, RoundedRectangle, Scene,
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
        # The original dot objects became lettered markers in the ordering.
        dots = dots_at(points)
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
        score = steps[1]
        for _ in range(3):
            order = rng.sample(recorded, 20)
            mean = step_lengths(points, order).mean()
            value = label(f"Mean step $= {mean:.4f}$", 0.38,
                          RIGHT_PANE + 3.56 * DOWN, GOLD)
            # Only the connections move. The tap locations never change.
            following = path(other, order, GOLD)
            self.play(FadeOut(trial), FadeOut(score), Create(following, rate_func=linear),
                      Succession(Wait(0.26), FadeIn(value, run_time=0.24)), run_time=0.5)
            trial, score = following, value
            self.wait(0.2)

        heading = label("All possible orders", 0.60, RIGHT_PANE + 2.19 * UP)
        factorial = label("$20!$", 1.13, RIGHT_PANE + 0.63 * UP, GOLD)
        size = label("$approx 2.43 times 10^18$", 0.61, RIGHT_PANE + 0.64 * DOWN)
        question = label("$bb(E)[T] = space ?$", 0.63, RIGHT_PANE + 2.13 * DOWN, GOLD)
        self.play(FadeOut(VGroup(second_frame, trial, other, titles, scores, steps[0], score)),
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
        question = label("When does this step count?", 0.69, 3.20 * UP, max_width=12)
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
        outline = RoundedRectangle(width=1.40, height=0.87, corner_radius=0.17,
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
        orientations = label("Two orientations", 0.58, 0.25 * DOWN)
        twice = label("$2 times$", 0.57, 1.80 * DOWN, BLUE_B)
        product = row(twice, arrangements.copy(), centre=1.80 * DOWN)
        self.play(FadeOut(objects), FadeIn(orientations),
                  outline.animate.stretch_to_fit_height(1.26), run_time=0.6)
        self.play(left.animate(path_arc=PI).move_to(slot(10)),
                  right.animate(path_arc=PI).move_to(slot(9)),
                  arrangements.animate.move_to(product[1]),
                  Succession(Wait(0.45), Write(twice, run_time=0.65)), run_time=1.1)
        self.wait(0.5)
        self.play(left.animate(path_arc=PI).move_to(slot(9)),
                  right.animate(path_arc=PI).move_to(slot(10)), run_time=0.8)

        # 1:53–2:00. Divide the favourable orders by all equally likely orders.
        uniform = label("Uniformly random order", 0.64, 2.82 * UP, max_width=12)
        event = label("$P(\"A and B adjacent\") =$", 0.59, 1.1 * DOWN, max_width=6.9)
        fraction = label("$ (2 times 19!)/(20!) $", 1.44, 1.1 * DOWN)
        fraction[:2].set_color(BLUE_B)
        fraction[2:5].set_color(GOLD)
        equal = label("$=$", 0.18, 1.1 * DOWN)
        tenth = label("$1/10$", 1.27, 1.1 * DOWN, GOLD)
        row(event, fraction, equal, tenth, centre=1.13 * DOWN, gap=0.30)
        self.play(FadeOut(orientations),
                  Succession(FadeOut(question, run_time=0.4), FadeIn(uniform, run_time=0.6)),
                  outline.animate.stretch_to_fit_height(0.87),
                  ReplacementTransform(twice, fraction[:2]),
                  ReplacementTransform(arrangements, fraction[2:5]),
                  run_time=1.0)
        self.play(Write(event), Write(fraction[5:]), run_time=1.2)
        self.wait(0.8)
        reduction = label("$= 2/20$", 1.12, 2.70 * DOWN, BLUE_B).set_x(fraction.get_x())
        self.play(Write(reduction), run_time=0.8)
        self.wait(0.6)
        self.play(ReplacementTransform(reduction[0], equal),
                  ReplacementTransform(reduction[1:], tenth), run_time=0.9)
        self.wait(1.7)
        return singles, left, right, VGroup(uniform, outline, event, fraction, equal), tenth

    def average_pairs(self, frame, dots, points, pairs, ordering):
        # 2:00–2:06. The same probability applies to every pair of labelled taps.
        singles, a, b, previous, tenth = ordering
        home = LEFT_PANE + SIDE * points
        probability = label('$P("adjacent") =$', 0.52, RIGHT_PANE)
        tenth_goal = tenth.copy().scale(0.83)
        row(probability, tenth_goal, centre=RIGHT_PANE + 1.90 * DOWN, gap=0.24)
        self.play(FadeOut(previous), FadeIn(frame),
                  a.animate.move_to(home[0]), b.animate.move_to(home[1]),
                  *(ReplacementTransform(p, q) for p, q in zip(singles, dots[2:])),
                  Transform(tenth, tenth_goal), FadeIn(probability), run_time=1.6)
        chords = VGroup(*(Line(home[i], home[j], color=BLUE_B, stroke_width=1.55,
                               stroke_opacity=0.48) for i, j in pairs))
        example = chords[0].copy().set_stroke(GOLD, 4.2, opacity=1).set_z_index(1)
        distance = label("$d_(i j) = norm(X_i - X_j)_2$", 0.68, RIGHT_PANE)
        distance[:3].set_color(GOLD)
        self.play(Create(example), Write(distance), run_time=1.0)
        self.wait(0.4)
        count = label("$binom(20,2) = 190$ pairs", 1.07, RIGHT_PANE + 2.14 * UP)
        count[6:9].set_color(BLUE_B)
        self.play(LaggedStart(*(Create(c) for c in chords[:19]), lag_ratio=0.10),
                  FadeOut(example), ReplacementTransform(a, dots[0]),
                  ReplacementTransform(b, dots[1]), run_time=0.9)
        self.play(LaggedStart(*(Create(chord) for chord in chords[19:]), lag_ratio=0.018),
                  Write(count), run_time=1.6)
        self.wait(0.5)

        # 2:06–2:15. By linearity each distance contributes its length times 1/10.
        expectation = label("$bb(E)[T] =$", 0.53, RIGHT_PANE)
        factor = label("$1/19$", 0.95, RIGHT_PANE, BLUE_B)
        total = label("$ sum_(i<j) d_(i j) $", 1.30, RIGHT_PANE)
        times = label("$dot$", 0.073, RIGHT_PANE)
        weight = tenth.copy().scale_to_fit_height(0.95)
        line = row(expectation, factor, total, times, weight, centre=RIGHT_PANE, gap=0.17)
        if line.width > 6.38:
            line.scale_to_fit_width(6.38)
        total.shift(0.20 * DOWN)  # Centre the summation sign above its subscript.
        note = label("19 steps per order", 0.43, RIGHT_PANE + 1.86 * DOWN, BLUE_B)
        # Pick out the actual path inside the full web of possible connections.
        selected = VGroup(*(chord.copy().set_stroke(BLUE_B, 3.7, opacity=1).set_z_index(1)
                            for (i, j), chord in zip(pairs, chords) if j == i + 1))
        self.play(FadeOut(distance), FadeOut(probability), FadeOut(tenth), run_time=0.6)
        self.play(Write(expectation), Write(factor), FadeIn(note),
                  LaggedStart(*(Create(edge) for edge in selected), lag_ratio=0.30), run_time=1.4)
        self.play(Write(total), FadeOut(selected), run_time=1.0)
        chance = label("One chance in ten", 0.46,
                       RIGHT_PANE + 1.86 * DOWN, GOLD)
        self.play(FadeOut(note), run_time=0.4)
        self.play(Write(times), Write(weight), FadeIn(chance), run_time=0.8)
        self.wait(1.2)

        # Slide the two factors together before combining the denominators.
        rearranged = row(*(item.copy() for item in (expectation, factor, times, weight, total)),
                         centre=RIGHT_PANE, gap=0.14)
        rearranged[-1].shift(0.20 * DOWN)
        multiplier = VGroup(times, weight)
        self.play(FadeOut(chance), multiplier.animate.shift(0.82 * UP),
                  total.animate.shift(0.64 * DOWN), run_time=0.3)
        self.play(expectation.animate.move_to(rearranged[0]), factor.animate.move_to(rearranged[1]),
                  multiplier.animate.set_x(rearranged[2:4].get_x()),
                  total.animate.set_x(rearranged[-1].get_x()), run_time=0.5)
        self.play(multiplier.animate.shift(0.82 * DOWN),
                  total.animate.shift(0.64 * UP), run_time=0.3)
        self.wait(0.4)
        combined = label(f"$1/{len(pairs)}$", factor.height, RIGHT_PANE, GOLD)
        final = row(expectation.copy(), combined, total.copy(), centre=RIGHT_PANE, gap=0.23)
        final[2].shift(0.20 * DOWN)
        self.play(expectation.animate.move_to(final[0]), total.animate.move_to(final[2]),
                  FadeOut(times), FadeOut(weight[:-1]),
                  ReplacementTransform(factor, combined[:-1]),
                  ReplacementTransform(weight[-1], combined[-1]), run_time=1.0)
        self.wait(1.1)
        return chords, VGroup(count, expectation, combined, total)

    def compare(self, frame, dots, chords, formula, pairs, observed):
        # 2:15–2:25. Straighten all 190 chords and pick out the 19 recorded steps.
        expected = np.mean(list(pairs.values()))
        bottom = LEFT_PANE + 2.60 * DOWN
        width, scale = 5.68, 4.55
        keys = list(pairs)
        ranked = sorted(range(len(pairs)), key=lambda i: pairs[keys[i]])
        base = Line(bottom + width / 2 * LEFT, bottom + width / 2 * RIGHT,
                    color=GREY_B, stroke_width=1.6)
        bars = VGroup()
        for k, index in enumerate(ranked):
            start = bottom + width * ((k + 0.5) / len(pairs) - 0.5) * RIGHT
            bars.add(Line(start, start + scale * pairs[keys[index]] * UP,
                          color=GOLD, stroke_width=1.9, stroke_opacity=0.72))

        def guide(value, colour):
            return DashedLine(base.get_start() + 0.12 * LEFT, base.get_end() + 0.12 * RIGHT,
                              dash_length=0.098, color=colour, stroke_width=3).shift(
                                  scale * value * UP).set_z_index(2)

        baseline, measured = guide(expected, GOLD), guide(observed, BLUE_B)
        title = label("Pairwise distances", 0.51, LEFT_PANE + 3.14 * UP)
        xlabel = label("Shortest to longest", 0.38, LEFT_PANE + 3.18 * DOWN, GREY_B)
        self.play(FadeOut(dots), FadeOut(frame), Create(base), FadeIn(title), run_time=0.6)
        self.play(LaggedStart(*(ReplacementTransform(chords[i], bar)
                                for i, bar in zip(ranked, bars)), lag_ratio=0.006),
                  FadeIn(xlabel), run_time=1.9)
        answer = label(f"$bb(E)[T] = {expected:.4f}$", 0.62, RIGHT_PANE + 1.85 * DOWN, GOLD)
        self.play(Create(baseline), Write(answer), run_time=1.0)
        self.wait(0.7)

        chosen = VGroup(*(bar for bar, index in zip(bars, ranked)
                          if keys[index][1] == keys[index][0] + 1))
        heading = label("This round", 0.60, RIGHT_PANE + 2.56 * UP)
        observed_value = label(f"$T_\"obs\" = {observed:.4f}$", 0.55,
                               RIGHT_PANE + 0.16 * DOWN, BLUE_B)
        self.play(FadeOut(formula), answer.animate.move_to(RIGHT_PANE + 1.24 * UP),
                  chosen.animate.set_stroke(BLUE_B, 3.4, opacity=1), run_time=0.9)
        self.play(Create(measured), Write(heading), Write(observed_value), run_time=0.9)
        rule = Line(RIGHT_PANE + 2.34 * LEFT, RIGHT_PANE + 2.34 * RIGHT,
                    color=GREY_B, stroke_width=1.6).shift(0.94 * DOWN)
        gap = label("$G = T_\"obs\" - bb(E)[T]$", 0.49, RIGHT_PANE + 1.60 * DOWN)
        value = label(f"$G = {observed - expected:+.4f}$", 0.57, RIGHT_PANE + 2.73 * DOWN)
        self.play(Create(rule), Write(gap), run_time=1.0)
        self.play(Write(value), run_time=0.9)
        self.wait(2.1)
