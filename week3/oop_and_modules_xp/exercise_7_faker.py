"""Exercise 7: generate fake users. Install the module first: pip install faker"""

from pprint import pprint

from faker import Faker

fake = Faker()
users = []


def add_users(number):
    """Add the given number of fake users to the list."""
    for _ in range(number):
        users.append({
            "name": fake.name(),
            "address": fake.address().replace("\n", ", "),
            "language_code": fake.language_code(),
        })


if __name__ == "__main__":
    add_users(5)
    pprint(users, sort_dicts=False)
