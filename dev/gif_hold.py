"""Keeps still what barely changes between a recording's frames. dev/make_gif.sh runs it.

    ffmpeg ... -f rawvideo -pix_fmt rgb24 - | python dev/gif_hold.py <width> <height> [<half_from> <half_to>]

Reads raw rgb24 frames, 15 a second, and writes them again. A GIF's frame costs what changed
since the one before, and the game's dark background flickers a little all the time, by
amounts no one sees: without this a frame in which nothing happens has about 27000 changed
pixels of 742000, and with it about 6700 (measured on a recording of the panel's options:
7.1 MB as it was, 3.1 MB with this).

A pixel is written as it was last written unless it now differs from that by more than HOLD
in one of its colours, so what is shown is never further than HOLD from the recording, and a
slow fade still goes through.

Between <half_from> and <half_to> (seconds from the first frame) every second frame is
written as the one before it: that part of the GIF has half the frames, each shown twice as
long (see make_gif.sh).

Needs numpy.
"""
import sys

import numpy as np

HOLD = 6    # of 255
FPS = 15


def main():
    width, height = int(sys.argv[1]), int(sys.argv[2])
    half = (float(sys.argv[3]), float(sys.argv[4])) if len(sys.argv) > 4 else None
    size = width * height * 3
    shown = None
    i = 0
    while True:
        data = sys.stdin.buffer.read(size)
        if len(data) < size:
            break
        frame = np.frombuffer(data, dtype=np.uint8).reshape(height, width, 3)
        left_out = half is not None and half[0] <= i / FPS <= half[1] and i % 2 == 1
        if shown is None:
            shown = frame.copy()
        elif not left_out:
            moved = np.abs(frame.astype(np.int16) - shown.astype(np.int16)).max(axis=2) > HOLD
            shown[moved] = frame[moved]
        sys.stdout.buffer.write(shown.tobytes())
        i += 1


if __name__ == "__main__":
    main()
