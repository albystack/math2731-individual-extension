"""Join the seven silent Manim clips without re-encoding. Run ./Render.command film."""

import av

from video_paths import CLIPS, VIDEO

OUTPUT = VIDEO / "TheGeometryOfHumanRandomness.mp4"
# Durations in seconds match the scene plan and narration in video/script/.
SECTIONS = [
    ("OpeningPuzzle", 25),
    ("ScatterExperiment", 30),
    ("DotSpacing", 30),
    ("ExpectedStep", 60),
    ("PermutationTest", 40),
    ("PredictingMovement", 70),
    ("TheReveal", 30),
]


def assemble():
    # Keep the previous film until every new clip has passed the checks.
    OUTPUT.parent.mkdir(exist_ok=True)
    temporary = OUTPUT.with_suffix(".part.mp4")
    with av.open(str(temporary), "w", options={"movflags": "+faststart"}) as film:
        track = None
        offset = 0
        for number, (name, seconds) in enumerate(SECTIONS, start=1):
            path = CLIPS / f"{number:02d}-{name}.mp4"
            with av.open(str(path)) as clip:
                video = clip.streams.video[0]
                if (clip.streams.audio or (video.width, video.height) != (1920, 1080)
                        or video.average_rate != 30 or video.frames != 30 * seconds
                        or video.duration * video.time_base != seconds):
                    raise ValueError(f"{name} must be {seconds}s of silent 1080p30 video.")

                if track is None:
                    # PyAV renamed its stream-copy method after version 13.
                    if hasattr(film, "add_stream_from_template"):
                        track = film.add_stream_from_template(video)
                    else:
                        track = film.add_stream(template=video)
                    time_base = video.time_base
                    header = video.codec_context.extradata
                if video.time_base != time_base or video.codec_context.extradata != header:
                    raise ValueError(f"Incompatible encoding in {name}. Run ./Render.command all.")

                # Offset presentation and decoding times by the preceding clips' duration.
                for packet in clip.demux(video):
                    if packet.dts is None:
                        continue
                    packet.pts += offset
                    packet.dts += offset
                    packet.stream = track
                    film.mux(packet)
                offset += video.duration

    temporary.replace(OUTPUT)
    print(f"Saved {OUTPUT}")


if __name__ == "__main__":
    assemble()
