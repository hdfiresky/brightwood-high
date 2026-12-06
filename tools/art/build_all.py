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
import gen_props
import gen_ui


def main():
    print("[1/6] ground tiles")
    gen_ground.build()
    print("[2/6] characters")
    gen_characters.build()
    print("[3/6] facilities")
    gen_facilities.build()
    print("[4/6] props and effects")
    gen_props.build()
    print("[5/6] font")
    gen_font.build_font(1, "font")
    gen_font.build_font(2, "font2x")
    gen_font.sample_image()
    print("[6/6] ui kit")
    gen_ui.build()
    print("art build complete")


if __name__ == "__main__":
    main()
