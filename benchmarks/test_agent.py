import unittest
from agent import rates, tool_ok


class Metrics(unittest.TestCase):
    def test_rates(self):
        # Four token intervals, five output tokens; prefill is not decode.
        self.assertEqual(rates(5, 1, 3, 5, 6), (2, 1, 2))
        self.assertEqual(rates(1, 0, 1, 1, 2), (0, 0.5, 1))

    def test_call(self):
        call = {'function': {'name': 'read_file', 'arguments': '{"path":"src/Cache.cs"}'}}
        self.assertTrue(tool_ok([call]))
        self.assertFalse(tool_ok([call, call]))
        self.assertFalse(tool_ok([]))
        call['function']['arguments'] = 'bad'
        self.assertFalse(tool_ok([call]))


if __name__ == '__main__':
    unittest.main()
