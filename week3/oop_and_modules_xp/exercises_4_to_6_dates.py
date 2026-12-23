"""Exercises 4, 5 and 6: the datetime module."""

from datetime import date, datetime


def show_current_date():
    """Exercise 4: display the current date."""
    print("Today is", date.today().strftime("%d/%m/%Y"))


def time_until_january_first(now=None):
    """Exercise 5: display the time left until January 1st."""
    now = now or datetime.now()
    left = datetime(now.year + 1, 1, 1) - now
    hours, remainder = divmod(left.seconds, 3600)
    minutes, seconds = divmod(remainder, 60)
    print(f"The 1st of January is in {left.days} days and {hours:02}:{minutes:02}:{seconds:02}")
    return left


def minutes_lived(birthdate, now=None):
    """Exercise 6: display the minutes lived since a birthdate written as DD/MM/YYYY."""
    now = now or datetime.now()
    born = datetime.strptime(birthdate, "%d/%m/%Y")
    if born > now:
        raise ValueError("The birthdate cannot be in the future")
    minutes = int((now - born).total_seconds() // 60)
    print(f"Born on {birthdate}, you have lived about {minutes:,} minutes")
    return minutes


if __name__ == "__main__":
    show_current_date()
    time_until_january_first()
    minutes_lived("15/06/1990")        # example date
