#!/usr/bin/env python3
import sys
import os

sys.path.insert(0, os.path.join(os.path.dirname(__file__), '..', 'src'))
from utils import add, multiply, subtract


def test_add():
    assert add(1, 2) == 3
    print("test_add: OK")


def test_multiply():
    assert multiply(3, 4) == 12
    print("test_multiply: OK")


def test_subtract():
    assert subtract(10, 4) == 6
    print("test_subtract: OK")


if __name__ == "__main__":
    test_add()
    test_multiply()
    test_subtract()
    print("All tests passed!")
