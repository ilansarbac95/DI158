"""Daily challenge: Build up a string."""
import random

REQUIRED_LENGTH = 10


def check_length(text):
    """Return the message that describes the length of the text."""
    if len(text) < REQUIRED_LENGTH:
        return "String not long enough."
    if len(text) > REQUIRED_LENGTH:
        return "String too long."
    return "Perfect string"


def build_up(text):
    """Print the text character by character: H, He, Hel..."""
    built = ""
    for character in text:
        built += character
        print(built)


def jumble(text):
    """Return the characters of the text in a random order."""
    characters = list(text)
    random.shuffle(characters)
    return "".join(characters)


def main():
    # Ask again until the string has exactly 10 characters
    while True:
        text = input(f"Enter a string of exactly {REQUIRED_LENGTH} characters: ")
        message = check_length(text)
        print(message)
        if message == "Perfect string":
            break

    print("First character:", text[0])
    print("Last character:", text[-1])
    build_up(text)

    # Bonus
    print("Jumbled string:", jumble(text))


if __name__ == "__main__":
    main()

# Example of execution:
#
# Enter a string of exactly 10 characters: HelloWorld
# Perfect string
# First character: H
# Last character: d
# H
# He
# Hel
# Hell
# Hello
# HelloW
# HelloWo
# HelloWor
# HelloWorl
# HelloWorld
# Jumbled string: dHloWlerol
