"""Exercise 3: random string of 5 uppercase and lowercase letters."""

import random
import string


def random_string(length=5):
    result = ""
    for _ in range(length):
        result += random.choice(string.ascii_letters)     # a-z and A-Z
    return result


if __name__ == "__main__":
    print(random_string())
