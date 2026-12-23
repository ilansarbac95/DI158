"""Exercise 1: a Currency class with dunder methods."""


class Currency:
    def __init__(self, currency, amount):
        self.currency = currency
        self.amount = amount

    def __str__(self):
        plural = "" if self.amount == 1 else "s"
        return f"{self.amount} {self.currency}{plural}"

    def __repr__(self):
        return str(self)

    def __int__(self):
        return int(self.amount)

    def _amount_of(self, other):
        """Return the number to add, or raise a TypeError if it is not possible."""
        if isinstance(other, Currency):
            if other.currency != self.currency:
                raise TypeError(
                    f"Cannot add between Currency type <{self.currency}> and <{other.currency}>")
            return other.amount
        if isinstance(other, (int, float)):
            return other
        raise TypeError(f"Cannot add Currency and {type(other).__name__}")

    def __add__(self, other):
        # c1 + 5 returns a number and does not modify c1
        return self.amount + self._amount_of(other)

    def __iadd__(self, other):
        # c1 += 5 modifies c1, which stays a Currency object
        self.amount += self._amount_of(other)
        return self


if __name__ == "__main__":
    c1 = Currency("dollar", 5)
    c2 = Currency("dollar", 10)
    c3 = Currency("shekel", 1)
    c4 = Currency("shekel", 10)

    print(c1)            # 5 dollars
    print(int(c1))       # 5
    print(repr(c1))      # 5 dollars
    print(c1 + 5)        # 10
    print(c1 + c2)       # 15
    print(c1)            # 5 dollars
    c1 += 5
    print(c1)            # 10 dollars
    c1 += c2
    print(c1)            # 20 dollars
    print(c3 + c4)       # 11

    # The error is caught, so that the program does not stop
    try:
        print(c1 + c3)
    except TypeError as error:
        print("TypeError:", error)
