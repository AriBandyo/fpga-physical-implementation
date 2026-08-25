import random
import sys
from pathlib import Path
import unittest

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "scripts"))
from reference_model import dot_product, pack_lanes, unpack_lanes


class ReferenceModelTest(unittest.TestCase):
    def test_known_vector(self):
        self.assertEqual(dot_product([1,2,3,4,5,6,7,8], [8,7,6,5,4,3,2,1]), 120)

    def test_maximum_value_does_not_overflow_accumulator(self):
        value = dot_product([0xFFFF] * 8, [0xFFFF] * 8)
        self.assertLess(value, 1 << 35)
        self.assertEqual(value, 8 * 0xFFFF * 0xFFFF)

    def test_pack_round_trip(self):
        rng = random.Random(7)
        for _ in range(100):
            lanes = [rng.randrange(1 << 16) for _ in range(8)]
            self.assertEqual(unpack_lanes(pack_lanes(lanes)), lanes)


if __name__ == "__main__":
    unittest.main()
