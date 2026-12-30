"""Section 3, Dot spacing (0:55–1:25). Run ./Render.command 3 in video/."""

from pathlib import Path

import av
import numpy as np
from manim import (
    BLACK, BLUE_B, DOWN, GREY_B, LEFT, PI, RIGHT, UP, WHITE,
    Circle, Create, DashedLine, Dot, FadeIn, FadeOut,
    GrowFromCenter, ImageMobject, LaggedStart, Line, Polygon, Scene,
    ShowPassingFlash, Succession, TransformFromCopy, UpdateFromAlphaFunc,
    VGroup, Wait, Write, config,
)

from section_01 import GOLD, RADIUS, SIDE, draw_path, lettering, path_orders
from section_02 import LEFT_PANE, RIGHT_PANE, pane, read_study


def nearest_neighbours(points):
    """For each tap, find its closest other tap in that round (as in R/02_spatial.R)."""
    offsets = points[..., :, None, :] - points[..., None, :, :]
    distances = np.linalg.norm(offsets, axis=-1)
    i = np.arange(points.shape[-2])
    distances[..., i, i] = np.inf  # Exclude self, but keep genuine repeated taps.
    return distances.argmin(axis=-1), distances.min(axis=-1)


def paired_spacing(distances, modes):
    """One (hidden, visible) pair per session. Average four rounds per condition."""
    scores = distances.mean(axis=-1)
    return np.column_stack([
        scores[modes == mode].reshape(-1, 4).mean(axis=1)
        for mode in ("hidden", "visible")
    ])


def dots_at(points, centre=LEFT_PANE):
    return VGroup(*(Dot(centre + SIDE * p, radius=RADIUS) for p in points)).set_z_index(3)


def label(source, height, position, colour=WHITE, max_width=6.45):
    text = lettering(source, height).set_color(colour)
    if text.width > max_width:
        text.scale_to_fit_width(max_width)
    return text.move_to(position)


def previous_frame(filename="ScatterExperiment.mp4"):
    """Use a preceding section's last frame for an opening dissolve."""
    movie = Path(__file__).with_name(filename)
    if not movie.exists():
        return None
    with av.open(str(movie)) as source:
        stream = source.streams.video[0]
        source.seek(max(0, stream.duration - 1), stream=stream)
        for frame in source.decode(video=0):
            last = frame
        image = ImageMobject(last.to_ndarray(format="rgb24"))
    return image.scale_to_fit_height(config.frame_height).set_z_index(8)


def search_circle(origin, neighbour):
    """Sweep out a disc until its rim first meets another dot."""
    delta = neighbour - origin
    radius = np.linalg.norm(delta)
    angle = np.arctan2(delta[1], delta[0])
    ring = Circle(radius=radius, color=GOLD, stroke_width=2.25, fill_opacity=0.085)
    spoke = Line(origin, neighbour, color=GOLD, stroke_width=3.6)
    compass = VGroup(ring.move_to(origin), spoke)

    def expand(group, alpha):
        a = angle - 1.4 * PI * (1 - alpha)
        r = max(alpha, 0.001) * radius
        group[0].width = 2 * r
        group[1].put_start_and_end_on(origin, origin + r * np.array([np.cos(a), np.sin(a), 0]))

    return compass, UpdateFromAlphaFunc(compass, expand)


class DotSpacing(Scene):
    def construct(self):
        self.camera.background_color = BLACK
        modes, study = read_study(all_modes=True)
        nearest, distances = nearest_neighbours(study)
        paired = paired_spacing(distances, modes)

        # Follow the same visible round as the first window in section 2.
        frame = pane(LEFT_PANE)
        points = study[0, 0]
        dots = dots_at(points)
        measures = self.measure(frame, dots, nearest[0, 0], distances[0, 0])
        self.compare(dots, measures, modes[0], distances[0].mean(axis=1), paired)
        self.change_order(frame, points, distances[0, 0].mean())

    def measure(self, frame, dots, nearest, lengths):
        # 0:55–0:59.7  Isolate one round and find the first dot's nearest neighbour.
        centre = 3.12 * RIGHT
        heading = label("Nearest neighbour", 0.61, centre + 2.36 * UP)
        definition = label("$ d_i = min_(j != i) norm(X_i - X_j)_2 $", 0.94, centre + 1.06 * UP)
        definition[:2].set_color(GOLD)
        first = label(f"$d_1 = {lengths[0]:.4f}$", 0.57, centre + 0.83 * DOWN, GOLD)
        start, end = dots[0], dots[nearest[0]]
        name_1 = label("$X_1$", 0.32, start.get_center() + 0.37 * UP, GOLD)
        name_2 = label(f"$X_({nearest[0]+1})$", 0.32, end.get_center() + 0.39 * DOWN, BLUE_B)
        compass, sweep = search_circle(start.get_center(), end.get_center())

        self.add(frame, dots)
        still = previous_frame()
        if still is not None:
            self.add(still)
        self.play(FadeOut(still) if still is not None else FadeIn(dots),
                  Succession(Wait(0.72), Write(heading, run_time=0.48)), run_time=1.2)
        self.play(start.animate.scale(1.55).set_color(GOLD), Write(name_1), run_time=0.5)
        self.play(sweep, Write(definition), run_time=1.4)
        self.play(end.animate.scale(1.45).set_color(BLUE_B), Write(name_2), Write(first),
                  ShowPassingFlash(Circle(radius=0.19, color=BLUE_B).move_to(end),
                                   time_width=0.9), run_time=0.8)
        self.wait(0.8)

        # 0:59.7–1:05.5  Copy all twenty distances into bars at exactly the same scale.
        links = VGroup(*(Line(dot.get_center(), dots[j].get_center(),
                              color=GOLD if i == 0 else BLUE_B, stroke_width=3)
                         for i, (dot, j) in enumerate(zip(dots, nearest))))
        base = centre + 0.94 * DOWN
        axis = Line(base + 2.85 * LEFT, base + 2.85 * RIGHT, stroke_width=1.5, color=GREY_B)
        bars = VGroup()
        for i, length in enumerate(lengths):
            foot = base + (i - 9.5) * 0.274 * RIGHT
            bars.add(Line(foot, foot + SIDE * length * UP, stroke_width=9,
                          color=GOLD if i == 0 else BLUE_B))
        mean = lengths.mean()
        midline = DashedLine(axis.get_start(), axis.get_end(), dash_length=0.082,
                             stroke_width=2.6, color=WHITE).shift(UP * SIDE * mean)
        equation = label(f"$ D = 1/20 sum_(i=1)^(20) d_i = {mean:.4f} $",
                         1.15, centre + 2.12 * DOWN)
        equation[0].set_color(BLUE_B)
        equation[-6:].set_color(BLUE_B)

        # Mutual neighbours share a segment. Keep the first one highlighted.
        self.add(links[0].set_z_index(1))
        self.play(
            FadeOut(VGroup(name_1, name_2, compass, first)),
            start.animate.scale(1 / 1.55).set_color(WHITE),
            end.animate.scale(1 / 1.45).set_color(WHITE),
            Create(axis), run_time=0.6,
        )
        self.play(LaggedStart(*(Create(link) for link in links[1:]), lag_ratio=0.12),
                  run_time=1.2)
        self.play(LaggedStart(*(TransformFromCopy(link, bar)
                                for link, bar in zip(links, bars)), lag_ratio=0.16),
                  run_time=1.6)
        self.play(Create(midline), Write(equation), run_time=1.2)
        self.wait(1.2)
        return VGroup(links, bars, axis, midline, equation, definition, heading)

    def compare(self, dots, measures, modes, round_means, paired):
        # 1:05.5–1:09.3  Four rounds per condition give a single point per session.
        origin = LEFT_PANE + (LEFT + DOWN) * SIDE / 2
        limit = max(0.20, np.ceil(20 * paired.max()) / 20)
        scale = SIDE / limit

        def position(x, y):
            return origin + scale * (x * RIGHT + y * UP)

        axes = VGroup(
            label("Visible", 0.46, LEFT_PANE + 3.21 * UP, BLUE_B),
            label("Hidden", 0.42, LEFT_PANE + 3.51 * DOWN, GOLD),
        )
        for v in np.linspace(0, limit, 5):
            tick = lettering(f"${v:.2f}$", 0.23)
            x, y = position(v, 0), position(0, v)
            axes.add(Line(x, x + 0.09 * DOWN, stroke_width=1.6),
                     Line(y, y + 0.09 * LEFT, stroke_width=1.6),
                     tick.copy().next_to(x, DOWN, buff=0.19),
                     tick.next_to(y, LEFT, buff=0.17))
        diagonal = DashedLine(origin, position(limit, limit), dash_length=0.10,
                              color=GREY_B, stroke_width=2)
        equality = label("Equal spacing", 0.27, position(0.74 * limit, 0.60 * limit),
                         GREY_B).rotate(PI / 4)
        x, y = paired[0]
        focus = Dot(position(x, y), radius=0.092).set_z_index(3)
        guides = VGroup(DashedLine(position(x, 0), position(x, y), color=GOLD, stroke_width=2),
                        DashedLine(position(0, y), position(x, y), color=BLUE_B, stroke_width=2))
        centre = 3.12 * RIGHT
        title = label("One session", 0.59, centre + 2.36 * UP)
        note = label("Four rounds per condition", 0.41, centre + 1.49 * DOWN)
        names, miniatures, values = VGroup(), VGroup(), VGroup()
        for i, (mode, colour) in enumerate([("hidden", GOLD), ("visible", BLUE_B)]):
            row = centre + (1.10 - 1.18 * i) * UP
            names.add(label(mode.title(), 0.42, row + 1.97 * LEFT, colour))
            values.add(label(f"${paired[0, i]:.4f}$", 0.41, row + 1.98 * RIGHT))
            for j, score in enumerate(round_means[modes == mode]):
                base = row + (j - 1.5) * 0.23 * RIGHT + 0.32 * DOWN
                miniatures.add(Line(base, base + score * 4.3 * UP,
                                     color=colour, stroke_width=8))

        self.play(FadeOut(measures), FadeOut(dots), run_time=0.5)
        self.play(FadeIn(axes), Write(title), FadeIn(names), run_time=0.8)
        self.play(LaggedStart(*(Create(line) for line in miniatures), lag_ratio=0.12),
                  FadeIn(note), run_time=0.8)
        self.play(FadeIn(values), Create(guides), run_time=0.8)
        self.play(GrowFromCenter(focus), run_time=0.4)
        self.wait(0.5)

        # 1:09.3–1:15.8  Above y = x, the visible rounds were more spread out.
        higher = paired[:, 1] > paired[:, 0]
        means = paired.mean(axis=0)
        summary = Path(__file__).parent / "media" / "spacing" / "summary.csv"
        stats = np.genfromtxt(summary, names=True, delimiter=",").view(np.recarray)
        np.testing.assert_allclose([len(paired), *means, means[1] - means[0]],
                                   [stats.sessions, stats.hidden, stats.visible, stats.difference])
        change = 100 * (means[1] / means[0] - 1)
        heading = label("Mean spacing", 0.60, centre + 2.36 * UP)
        averages = VGroup(*(label(f"${score:.4f}$", 0.45, value.get_center())
                            for score, value in zip(means, values)))
        points = VGroup(*(Dot(position(*p), radius=0.057, color=WHITE,
                              stroke_color=BLACK, stroke_width=0.85)
                          for p in paired)).set_z_index(2)
        count = label(f"{higher.sum()} of {len(paired)} above the line",
                      0.38, centre + 3.00 * DOWN)
        gain = label(f"${stats.difference:+.4f}$  (${change:+.1f}%$)",
                     0.53, centre + 1.17 * DOWN, BLUE_B)
        interval = label(f"95% CI for difference  [${stats.lower:.4f}, {stats.upper:.4f}$]",
                         0.34, centre + 2.06 * DOWN, GREY_B, max_width=6.2)
        region = Polygon(origin, position(limit, limit), position(0, limit),
                         fill_color=BLUE_B, fill_opacity=0.10, stroke_width=0).set_z_index(-1)
        self.play(FadeOut(guides), FadeOut(note), FadeOut(miniatures),
                  FadeOut(values), FadeOut(title), Create(diagonal), run_time=0.7)
        self.add(points[0])
        self.remove(focus)
        self.play(
            Write(heading), FadeIn(equality),
            LaggedStart(*(GrowFromCenter(point) for point in points[1:]), lag_ratio=0.034),
            FadeIn(averages), run_time=1.6,
        )
        self.play(FadeIn(region), *(d.animate.set_color(BLUE_B) for d, up in zip(points, higher)
                                    if up), Write(count), run_time=1.1)
        self.play(Write(gain), FadeIn(interval), run_time=0.8)
        self.wait(2.3)

        # 1:15.8–1:16.4  Leave the window in place for the two paths.
        self.play(FadeOut(VGroup(points, axes, region, diagonal, equality, heading,
                                 names, averages, gain, interval, count)), run_time=0.6)

    def change_order(self, frame, points, spacing):
        # 1:16.4–1:25  The locations are fixed, but the consecutive steps change.
        centres = [LEFT_PANE, RIGHT_PANE]
        colours = [BLUE_B, GOLD]
        shuffled, recorded = path_orders()
        orders = [recorded, shuffled]
        fields = [dots_at(points, p) for p in centres]
        titles, scores, steps = VGroup(), VGroup(), VGroup()
        for centre, title, order, colour in zip(centres, ["Recorded", "Shuffled"], orders, colours):
            lengths = np.linalg.norm(np.diff(points[order], axis=0), axis=1)
            titles.add(label(title + " order", 0.53, centre + 3.29 * UP, colour))
            scores.add(label(f"$D = {spacing:.4f}$", 0.34, centre + 3.01 * DOWN))
            steps.add(label(f"Mean step $= {lengths.mean():.4f}$", 0.38,
                            centre + 3.56 * DOWN, colour))
        self.play(
            LaggedStart(*(GrowFromCenter(d) for d in fields[0]), lag_ratio=0.06),
            run_time=0.5,
        )
        self.play(
            TransformFromCopy(VGroup(frame, fields[0]), VGroup(pane(RIGHT_PANE), fields[1])),
            run_time=0.8,
        )
        self.play(FadeIn(titles), FadeIn(scores), run_time=0.7)
        paths = [draw_path(dots, order, colour)
                 for dots, order, colour in zip(fields, orders, colours)]
        self.play(*(anim for _, _, pair in paths for anim in pair), run_time=3.6)
        self.play(*(FadeOut(tip) for _, tip, _ in paths), Write(steps), run_time=0.9)
        self.wait(2.1)
