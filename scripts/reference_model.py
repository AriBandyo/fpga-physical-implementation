#!/usr/bin/env python3
"""Bit-accurate reference model for the eight-lane unsigned dot product."""

from __future__ import annotations

LANES = 8


def dot_product(a: list[int], b: list[int], data_w: int = 16) -> int:
    if len(a) != LANES or len(b) != LANES:
        raise ValueError(f"expected {LANES} lanes")
    mask = (1 << data_w) - 1
    return sum((x & mask) * (y & mask) for x, y in zip(a, b))


def pack_lanes(values: list[int], data_w: int = 16) -> int:
    if len(values) != LANES:
        raise ValueError(f"expected {LANES} lanes")
    mask = (1 << data_w) - 1
    packed = 0
    for lane, value in enumerate(values):
        packed |= (value & mask) << (lane * data_w)
    return packed


def unpack_lanes(bus: int, data_w: int = 16) -> list[int]:
    mask = (1 << data_w) - 1
    return [(bus >> (lane * data_w)) & mask for lane in range(LANES)]


if __name__ == "__main__":
    a = [1, 2, 3, 4, 5, 6, 7, 8]
    b = [8, 7, 6, 5, 4, 3, 2, 1]
    print(dot_product(a, b))
