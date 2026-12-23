"""Week 3, Exercises XP: Python File I/O and JSON. Ilan Sarbac"""

import io
import json
import os
import random
import urllib.request
import zipfile

FOLDER = os.path.dirname(os.path.abspath(__file__))
WORDS_FILE = os.path.join(FOLDER, "words.txt")
JSON_FILE = os.path.join(FOLDER, "employee.json")
WORDS_URL = ("https://media.githubusercontent.com/media/devtlv/Datasets-GEN-AI-Bootcamp/"
             "main/Week%202/W2D4/words.zip")


# ---------- Exercise 1: Random Sentence Generator ----------

def download_words(url=WORDS_URL):
    """Download the word list of the course if it is not already in the folder."""
    if not os.path.exists(WORDS_FILE):
        with urllib.request.urlopen(url) as response:
            with zipfile.ZipFile(io.BytesIO(response.read())) as archive:
                archive.extract("words.txt", FOLDER)


def get_words_from_file(file_path):
    """Read a file and return the list of its words."""
    with open(file_path, "r", encoding="utf-8") as file:
        return file.read().split()


def get_random_sentence(length):
    """Return a lowercase sentence of the given number of random words."""
    words = get_words_from_file(WORDS_FILE)
    return " ".join(random.choice(words) for _ in range(length)).lower()


def main():
    print("This program creates a random sentence from a list of words.")
    try:
        length = int(input("How many words, between 2 and 20? "))
    except ValueError:
        print("Error: please enter a whole number.")
        return
    if not 2 <= length <= 20:
        print("Error: the number must be between 2 and 20.")
        return

    try:
        download_words()
        print(get_random_sentence(length))
    except OSError as error:         # no internet connection, or unreadable file
        print("Error: the word list is not available.", error)


# ---------- Exercise 2: Working with JSON ----------

SAMPLE_JSON = """{
   "company": {
      "employee": {
         "name": "emma",
         "payable": {
            "salary": 7000,
            "bonus": 800
         }
      }
   }
}"""


def update_employee():
    # Step 1: turn the JSON text into a dictionary
    data = json.loads(SAMPLE_JSON)
    employee = data["company"]["employee"]

    # Step 2: read the nested "salary" key
    print("Salary:", employee["payable"]["salary"])

    # Step 3: add the birth date
    employee["birth_date"] = "1995-08-22"

    # Step 4: save the result
    with open(JSON_FILE, "w", encoding="utf-8") as file:
        json.dump(data, file, indent=4)
    print("Saved in", os.path.basename(JSON_FILE))


if __name__ == "__main__":
    main()
    print()
    update_employee()
