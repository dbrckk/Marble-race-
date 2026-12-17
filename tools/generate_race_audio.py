#!/usr/bin/env python3
"""Compatibility shim: adaptive wind, percussion stem, mechanism loop, bridge
rolling loops and tonal cues are authored with the world scores by
tools/generate_soundtracks.py so every loop shares one mastering chain.
Running this script regenerates those categories through that generator."""
from pathlib import Path
import runpy
import sys

SCRIPT = Path(__file__).with_name("generate_soundtracks.py")
sys.argv = [str(SCRIPT), "perc", "loops", "sfx"]
runpy.run_path(str(SCRIPT), run_name="__main__")
