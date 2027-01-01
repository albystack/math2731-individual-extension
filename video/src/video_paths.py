"""Shared paths, independent of the directory used to start the renderer."""

from pathlib import Path

VIDEO = Path(__file__).resolve().parents[1]
CLIPS = VIDEO / "clips"
BUILD = VIDEO / ".build"
RESULTS = VIDEO.parent / "results"
