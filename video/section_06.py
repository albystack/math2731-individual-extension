"""Section 6, Predicting movement (3:05–4:15). Run ./Render.command 6 in video/."""

from pathlib import Path

import numpy as np
from manim import (
    BLACK, BLUE_B, DOWN, GREY_B, LEFT, RIGHT, UP, WHITE,
    Circle, Create, DashedLine, Dot, FadeIn, FadeOut, GrowFromEdge,
    LaggedStart, Line, Rectangle, ReplacementTransform, Scene, Square,
    UpdateFromAlphaFunc, VGroup, Write, linear,
)

from section_01 import GOLD
from section_03 import label
from section_05 import session_plot


DATA = Path(__file__).resolve().parent / "media" / "prediction"
CENTRE = 3.25 * RIGHT


def read_data():
    """All scores, pairings and leave-one-out fits come from section_06.R."""
    scores = np.genfromtxt(DATA / "scores.csv", names=True, delimiter=",").view(np.recarray)
    stats = np.genfromtxt(DATA / "summary.csv", names=True, delimiter=",").view(np.recarray)
    rounds = np.loadtxt(DATA / "rounds.csv", delimiter=",", skiprows=1)
    orders = np.loadtxt(DATA / "pairings.csv", delimiter=",", skiprows=1, dtype=int).T - 1
    sims = np.loadtxt(DATA / "correlations.csv", skiprows=1)
    demo, = np.flatnonzero(scores.example)
    x, y = scores.visible, scores.hidden
    np.testing.assert_allclose(rounds.mean(axis=0), [x[demo], y[demo]])
    np.testing.assert_allclose(np.corrcoef(x, y)[0, 1], stats.r)
    np.testing.assert_allclose([np.corrcoef(x, y[p])[0, 1] for p in orders], sims[:len(orders)])
    np.testing.assert_allclose(scores.predicted, scores.intercept + scores.slope * x)
    np.testing.assert_allclose(scores.baseline, (sum(y) - y) / (len(y) - 1))
    np.testing.assert_allclose(scores.direct, x)
    for prediction, rmse in ((scores.baseline, stats.baseline_rmse),
                             (scores.predicted, stats.model_rmse),
                             (scores.direct, stats.direct_rmse)):
        np.testing.assert_allclose(np.sqrt(np.mean((y - prediction)**2)), rmse)
    if len(x) != stats.sessions or (abs(sims) >= abs(stats.r) - 1e-12).sum() != stats.extreme:
        raise ValueError("Rebuild prediction data with ./Render.command 6.")
    return scores, stats, rounds, orders, sims, demo


def text(source, y, height=0.50, colour=WHITE):
    return label(source, height, CENTRE + y * UP, colour, max_width=6.60)


class ScorePlot:
    """One common scale for visible and hidden mean step gaps."""
    def __init__(self, scores):
        self.side = 5.49
        self.centre = 3.24 * LEFT + 0.10 * UP
        values = np.r_[scores.visible, scores.hidden, scores.predicted]
        self.low = np.floor((values.min() - 0.012) * 20) / 20
        self.high = np.ceil((values.max() + 0.012) * 20) / 20
        self.origin = self.centre - (RIGHT + UP) * self.side / 2
        self.scale = self.side / (self.high - self.low)
        border = Square(side_length=self.side, stroke_width=1.6, color=GREY_B)
        self.axes = VGroup(
            border.move_to(self.centre),
            label("Visible $V$", 0.43, self.centre + 3.58 * DOWN, BLUE_B),
            label("Hidden $H$", 0.43, self.centre + 3.25 * UP, GOLD),
        )
        for k in range(int(np.ceil(self.low * 10)), int(np.floor(self.high * 10)) + 1):
            v = k / 10
            tick = label(f"${v:g}$", 0.225, self.centre)
            a, b = self.at(v, self.low), self.at(self.low, v)
            self.axes.add(Line(a, a + 0.08 * DOWN, stroke_width=1.4),
                          Line(b, b + 0.08 * LEFT, stroke_width=1.4),
                          tick.copy().next_to(a, DOWN, buff=0.14),
                          tick.next_to(b, LEFT, buff=0.13))
        self.axes.add(self.vertical(0, self.high, GREY_B), self.horizontal(0, self.high, GREY_B))

    def at(self, x, y):
        return self.origin + self.scale * ((x - self.low) * RIGHT + (y - self.low) * UP)

    def vertical(self, x, y, colour):
        return DashedLine(self.at(x, self.low), self.at(x, y), color=colour,
                          stroke_width=1.7, dash_length=0.069)

    def horizontal(self, y, x, colour):
        return DashedLine(self.at(self.low, y), self.at(x, y), color=colour,
                          stroke_width=1.7, dash_length=0.069)

    def same_sign(self):
        regions = VGroup()
        for limit, colour in ((self.low, BLUE_B), (self.high, GOLD)):
            square = Square(side_length=abs(limit) * self.scale, stroke_width=0,
                            fill_color=colour, fill_opacity=0.13)
            regions.add(square.move_to(self.at(limit / 2, limit / 2)))
        return regions.set_z_index(-1)


class PredictingMovement(Scene):
    def construct(self):
        self.camera.background_color = BLACK
        self.scores, self.stats, self.rounds, self.orders, self.sims, self.demo = read_data()
        self.n = len(self.scores)
        self.plot = ScorePlot(self.scores)
        self.x, self.y = self.scores.visible, self.scores.hidden
        self.dots = VGroup(*(Dot(self.plot.at(x, y), radius=0.061, color=WHITE,
                                stroke_color=BLACK, stroke_width=0.85)
                             for x, y in zip(self.x, self.y))).set_z_index(2)
        self.point = self.dots[self.demo]
        self.pair_scores()
        self.permute()
        self.predict()
        self.compare()

    def pair_scores(self):
        # 3:05–3:15. Unfold the previous strip plot into one pair per session.
        gaps = (self.x + self.y) / 2
        *labels, old = session_plot(gaps)
        order = np.argsort(gaps)
        selected = old[list(order).index(self.demo)]
        self.add(*labels, old)
        halo = Circle(radius=0.23, color=WHITE, stroke_width=2.5).move_to(selected)
        self.play(Create(halo), run_time=0.6)
        self.play(FadeOut(VGroup(*labels)), FadeIn(self.plot.axes),
                  halo.animate.move_to(self.point),
                  *(ReplacementTransform(dot, self.dots[i]) for dot, i in zip(old, order)),
                  run_time=1.6)
        self.others = VGroup(*(d for d in self.dots if d is not self.point))
        title = text("One session", 2.82, 0.62)
        self.play(Write(title), self.others.animate.set_opacity(0.22),
                  self.point.animate.set_color(GOLD).scale(1.40), run_time=0.9)

        columns = VGroup()
        x, y = self.x[self.demo], self.y[self.demo]
        guides = VGroup(self.plot.vertical(x, y, BLUE_B), self.plot.horizontal(y, x, GOLD))
        for i, (name, symbol, colour) in enumerate((("Visible", "V", BLUE_B),
                                                    ("Hidden", "H", GOLD))):
            centre = CENTRE + (i - 0.5) * 3.34 * RIGHT
            heading = label(name, 0.46, centre + 1.79 * UP, colour)
            numbers = VGroup(*(label(f"${g:+.4f}$", 0.36, centre + (0.92 - k * 0.59) * UP)
                               for k, g in enumerate(self.rounds[:, i])))
            rule = Line(centre + 1.20 * LEFT, centre + 1.20 * RIGHT,
                        color=GREY_B, stroke_width=1.6).shift(1.40 * DOWN)
            average = label(f"${symbol} = {(x, y)[i]:+.4f}$", 0.385, centre + 2.02 * DOWN, colour)
            columns.add(VGroup(heading, numbers, rule, average))
            self.play(FadeIn(heading), LaggedStart(*(FadeIn(num, shift=0.10 * UP)
                                                     for num in numbers), lag_ratio=0.28),
                      run_time=1.1)
            self.play(Create(rule), Write(average), Create(guides[i]), run_time=1.1)
        note = text("A change of sign", -3.05, 0.43)
        self.play(Write(note), run_time=0.9)
        self.wait(1.6)

        # 3:15–3:22. Highlight equal signs, then quantify the association.
        regions = self.plot.same_sign()
        count = text(f"{int(self.stats.same)} of {self.n} sessions", 2.35, 0.61)
        meaning = text("Same sign in both conditions", 1.38, 0.38)
        rule = Line(CENTRE + 2.74 * LEFT, CENTRE + 2.74 * RIGHT,
                    color=GREY_B, stroke_width=1.6).shift(0.58 * UP)
        formula = text('$ r = ("Cov"(V,H))/(s_V s_H) $', -0.45, 1.26)
        self.correlation = text(f"$r = {self.stats.r:.3f}$", -2.18, 0.70, BLUE_B)
        self.play(FadeOut(VGroup(title, columns, guides, note, halo)),
                  self.others.animate.set_opacity(1), self.point.animate.scale(1 / 1.40),
                  run_time=0.8)
        self.play(FadeIn(regions), Write(count), FadeIn(meaning), run_time=1.3)
        self.wait(0.8)
        self.play(Create(rule), Write(formula), run_time=1.3)
        self.play(Write(self.correlation), run_time=0.9)
        self.wait(1.9)
        self.summary = VGroup(regions, count, meaning, rule, formula)

    def permute(self):
        # 3:22–3:31. Move dots vertically so every visible score stays fixed.
        title = text("Shuffle the pairings", 2.62, 0.61)
        mapping = text("$ (V_i, H_i) arrow.r (V_i, H_(pi(i))) $", 1.16, 0.65)
        keep = text("Keep the visible scores fixed", 0.02, 0.42, BLUE_B)
        self.play(FadeOut(self.summary), FadeOut(self.correlation), run_time=0.6)
        self.play(Write(title), Write(mapping), FadeIn(keep), run_time=1.3)
        previous = None
        for j, order in enumerate(self.orders):
            number = text(f"Shuffle {j + 1}", -1.30, 0.41, GREY_B)
            score = text(f"$r = {self.sims[j]:+.3f}$", -2.34, 0.56, GOLD)
            trails = VGroup(*(Line(d.get_center(), self.plot.at(x, self.y[k]),
                                   stroke_width=1.5, stroke_opacity=0.27, color=BLUE_B)
                              for d, x, k in zip(self.dots, self.x, order)))
            out = [FadeOut(previous)] if previous is not None else []
            self.play(FadeIn(trails), *out, run_time=0.3)
            self.play(*(dot.animate.move_to(self.plot.at(x, self.y[k]))
                        for dot, x, k in zip(self.dots, self.x, order)), run_time=0.9)
            self.play(FadeOut(trails), FadeIn(number), FadeIn(score), run_time=0.4)
            self.wait(0.5)
            previous = VGroup(number, score)
        self.play(FadeOut(VGroup(title, mapping, keep, previous)), run_time=0.8)

        # 3:31–3:40. The full permutation distribution and both correlation cutoffs.
        title = text(f"{len(self.sims):,} random pairings", 2.83, 0.52)
        base = CENTRE + 0.47 * DOWN
        width = 6.05

        def at(r):
            return base + r * width / 2 * RIGHT

        axis = VGroup(Line(at(-1), at(1), stroke_width=1.8))
        for v in (-1, -0.5, 0, 0.5, 1):
            axis.add(Line(at(v), at(v) + 0.09 * DOWN, stroke_width=1.6),
                     label(f"${v}$", 0.25, at(v) + 0.35 * DOWN))
        counts, bounds = np.histogram(self.sims, bins=73, range=(-1, 1))
        bars = VGroup()
        for left, right, count in zip(bounds, bounds[1:], counts):
            if count:
                rect = Rectangle(width=0.90 * width / len(counts), stroke_width=0,
                                 height=2.35 * count / counts.max(),
                                 fill_color=GOLD, fill_opacity=0.87)
                bars.add(rect.move_to(at((left + right) / 2), aligned_edge=DOWN))
        actual = Line(at(self.stats.r), at(self.stats.r) + 2.48 * UP,
                      stroke_width=3.3, color=BLUE_B)
        opposite = DashedLine(at(-self.stats.r), at(-self.stats.r) + 2.48 * UP,
                              dash_length=0.12, stroke_width=2.6, color=BLUE_B)
        observed = text(f"Observed $r = {self.stats.r:.3f}$", -1.62, 0.47, BLUE_B)
        pvalue = text(f'$ p_"MC" = ({int(self.stats.extreme)} + 1)/({len(self.sims)} + 1)'
                      f' = {self.stats.p:.5f} $', -2.91, 1.07)
        self.play(Write(title), FadeIn(axis), run_time=0.9)
        self.play(LaggedStart(*(GrowFromEdge(bar, DOWN) for bar in bars),
                              lag_ratio=0.08), run_time=1.7)
        self.play(*(dot.animate.move_to(self.plot.at(x, y))
                    for dot, x, y in zip(self.dots, self.x, self.y)),
                  Create(actual), Write(observed), run_time=1.4)
        self.play(Create(opposite), run_time=0.7)
        self.wait(0.6)
        self.play(Write(pvalue), run_time=1.4)
        self.wait(2.3)
        self.test_result = VGroup(title, axis, bars, actual, opposite, observed, pvalue)

    def predict(self):
        # 3:40–3:45. Remove the entire example session before fitting anything.
        i = self.demo
        x, y = self.x[i], self.y[i]
        forecast = self.scores.predicted[i]
        at = self.plot.at
        question = text("Can we predict $H$?", 2.73, 0.58)
        ring = Circle(radius=0.23, color=GOLD, stroke_width=2.8).move_to(self.point)
        projection = self.plot.vertical(x, y, BLUE_B)
        input_dot = Dot(at(x, self.plot.low), radius=0.088, color=BLUE_B).set_z_index(4)
        known = text(f"$V_i = {x:+.4f}$", 1.11, 0.54, BLUE_B)
        unknown = text("$H_i = space ?$", -1.02, 0.56, GOLD)
        self.play(FadeOut(self.test_result), Create(ring), run_time=0.8)
        self.play(Write(question), Create(projection), run_time=1.0)
        self.play(FadeOut(ring), self.point.animate.move_to(input_dot).set_color(BLUE_B),
                  Write(known), run_time=1.1)
        self.remove(self.point)
        self.add(input_dot)
        self.play(FadeOut(projection), Write(unknown), run_time=0.8)
        self.wait(1.3)

        # 3:45–3:51. Only the visible score enters the prediction.
        fit_title = text(f"Fit on {self.n - 1} sessions", 2.74, 0.57)
        equation = text("$ hat(H)_i = a_(-i) + b_(-i) V_i $", -0.14, 0.66)
        fitted = self.fitted_line(i)
        mark = Circle(radius=0.104, color=BLUE_B, stroke_width=3.5, fill_color=BLACK,
                      fill_opacity=1).move_to(at(x, forecast)).set_z_index(4)
        guides = VGroup(self.plot.vertical(x, forecast, BLUE_B),
                        self.plot.horizontal(forecast, x, BLUE_B))
        predicted = text(f"$hat(H)_i = {forecast:+.4f}$", -1.53, 0.62, BLUE_B)
        self.play(FadeOut(question), FadeOut(unknown), run_time=0.5)
        self.play(Write(fit_title), Create(fitted), run_time=1.3)
        self.play(Write(equation), run_time=1.1)
        self.play(Create(guides[0]), FadeIn(mark), run_time=0.9)
        self.play(Create(guides[1]), Write(predicted), run_time=1.0)
        self.wait(1.2)

        # 3:51–3:56. Reveal the held-out target and draw the actual residual.
        self.point.move_to(at(x, y)).set_color(GOLD).set_z_index(4)
        target = text(f"$H_i = {y:+.4f}$", -2.73, 0.57, GOLD)
        miss = Line(at(x, forecast), at(x, y), color=GOLD, stroke_width=3.7).set_z_index(3)
        reality = self.plot.horizontal(y, x, GOLD)
        self.play(FadeIn(self.point, scale=2), FadeIn(ring), Create(reality),
                  Write(target), run_time=1.1)
        self.play(FadeOut(ring), Create(miss), self.others.animate.set_opacity(0.45),
                  run_time=0.9)
        self.wait(2.2)
        self.play(FadeOut(VGroup(fit_title, known, equation, predicted, target, input_dot,
                                 mark, guides, miss, reality)),
                  self.point.animate.set_color(WHITE), self.others.animate.set_opacity(1),
                  run_time=0.8)
        self.cross_validate(fitted)

    def fitted_line(self, i):
        # Clip the regression line to the square if the fitted slope is steep.
        a, b = self.scores.intercept[i], self.scores.slope[i]
        low, high = self.plot.low, self.plot.high
        if b:
            start, stop = sorted(((low - a) / b, (high - a) / b))
            low, high = max(low, start), min(high, stop)
        return Line(self.plot.at(low, a + b * low), self.plot.at(high, a + b * high),
                    color=BLUE_B, stroke_width=3.1)

    def residuals(self, predictions, colour):
        # Draw each error at that session's own visible score.
        errors = VGroup()
        for i in np.argsort(self.x):
            x = self.x[i]
            start = self.plot.at(x, predictions[i])
            end = self.plot.at(x, self.y[i])
            errors.add(VGroup(Line(start, end, stroke_width=2.05, color=colour),
                              Dot(start, radius=0.034, color=colour)))
        return errors

    def cross_validate(self, fitted):
        # 3:56–4:05. Each residual comes from its own fit to the other sessions.
        heading = text("Leave one out", 2.72, 0.65)
        count = text(f"{self.n} fits, {self.n} predictions", 1.57, 0.46, BLUE_B)
        formula = text(f'$ sqrt(1/{self.n} sum_(i=1)^({self.n}) (H_i - hat(H)_i)^2) $',
                       -1.56, 1.56)
        name = text("Root mean square error", -0.10, 0.47)
        self.model_errors = self.residuals(self.scores.predicted, BLUE_B)
        self.play(Write(heading), FadeIn(count), run_time=1.1)
        sweep = np.argsort(self.x)

        def show_fold(line, alpha):
            # Follow the fitted lines in x-order, updating the training set each time.
            k = min(int(alpha * self.n), self.n - 1)
            line.become(fits[k])

        fits = [self.fitted_line(i) for i in sweep]
        self.play(UpdateFromAlphaFunc(fitted, show_fold, rate_func=linear),
                  LaggedStart(*(FadeIn(segment) for segment in self.model_errors),
                              lag_ratio=0.5, rate_func=linear), run_time=4.0)
        self.play(FadeOut(fitted), Write(name), run_time=0.9)
        self.play(Write(formula), run_time=1.4)
        self.wait(1.6)
        self.cv_text = VGroup(heading, count, name, formula)

    def compare(self):
        # 4:05–4:15. Compare errors on the same held-out sessions.
        base = float(self.stats.baseline_rmse)
        model = float(self.stats.model_rmse)
        direct = float(self.stats.direct_rmse)
        baseline_errors = self.residuals(self.scores.baseline, GOLD)
        regression_errors = self.residuals(self.scores.predicted, BLUE_B)
        copy_errors = self.residuals(self.scores.direct, WHITE)
        low, high = self.plot.low, self.plot.high
        identity = DashedLine(self.plot.at(low, low), self.plot.at(high, high),
                              color=WHITE, dash_length=0.09, stroke_width=2.2)
        header = text("Prediction error", 2.97, 0.59)
        subtitle = text("Leave-one-out RMSE", 2.18, 0.35, GREY_B)
        scale = 3.94 / max(base, model, direct)

        def metric(title, y, value, colour):
            start = CENTRE + 2.92 * LEFT + y * UP
            caption = text(title, y + 0.50, 0.36, colour).align_to(start, LEFT)
            bar = Rectangle(width=scale * value, height=0.25, fill_color=colour,
                            fill_opacity=0.91, stroke_width=0).move_to(start, aligned_edge=LEFT)
            number = text(f"${value:.5f}$", y, 0.33).shift(2.12 * RIGHT)
            return caption, bar, number

        mean_name, long_bar, larger = metric(f"Mean of the other {self.n - 1}", 0.98, base, GOLD)
        fit_name, short_bar, smaller = metric("Linear regression", -0.32, model, BLUE_B)
        copy_name, copy_bar, copied = metric("Copy the visible score   $hat(H) = V$",
                                            -1.62, direct, WHITE)
        note = text("Lower error is better", -2.91, 0.38, GREY_B)
        self.play(FadeOut(self.cv_text), run_time=0.5)
        self.play(FadeIn(header), FadeIn(subtitle), FadeIn(mean_name),
                  ReplacementTransform(self.model_errors, baseline_errors), run_time=1.0)
        self.play(GrowFromEdge(long_bar, LEFT), Write(larger), run_time=0.8)
        self.wait(0.5)
        self.play(FadeIn(fit_name), ReplacementTransform(baseline_errors, regression_errors),
                  run_time=0.9)
        self.play(GrowFromEdge(short_bar, LEFT), Write(smaller), run_time=0.8)
        self.wait(0.6)
        self.play(FadeIn(copy_name), Create(identity),
                  ReplacementTransform(regression_errors, copy_errors), run_time=0.9)
        self.play(GrowFromEdge(copy_bar, LEFT), Write(copied), run_time=0.8)
        self.play(FadeIn(note), run_time=0.6)
        self.wait(2.6)
