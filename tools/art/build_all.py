"""Regenerate every art asset deterministically. Run from anywhere:

    python tools/art/build_all.py

All sources live in this directory and are kept under version control.
"""
from __future__ import annotations

import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import gen_characters
import gen_facilities
import gen_font
import gen_ground
import gen_icon
import gen_props
import gen_ui
import export_aseprite


def main():
    print("[1/8] ground tiles")
    gen_ground.build()
    print("[2/8] characters")
    gen_characters.build()
    print("[3/8] facilities")
    gen_facilities.build()
    print("[4/8] props and effects")
    gen_props.build()
    print("[5/8] font")
    gen_font.build_font(1, "font")
    gen_font.build_font(2, "font2x")
    gen_font.sample_image()
    print("[6/8] ui kit")
    gen_ui.build()
    print("[7/8] launcher icon")
    gen_icon.build()
    print("[8/8] aseprite sources")
    export_aseprite.convert()
    print("art build complete")


if __name__ == "__main__":
    main()
