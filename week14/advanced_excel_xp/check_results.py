"""Recalculate the results of the Excel exercises with pandas and compare them with the workbooks.

Usage: python check_results.py   (needs pandas and openpyxl)
"""
import warnings
from pathlib import Path

import openpyxl
import pandas as pd

warnings.filterwarnings("ignore", module="openpyxl")
FOLDER = Path(__file__).parent


def sheet_rows(file_name, sheet, first_row):
    """Return the non-empty rows of a sheet, with the values calculated by the spreadsheet."""
    workbook = openpyxl.load_workbook(FOLDER / file_name, data_only=True)
    rows = workbook[sheet].iter_rows(min_row=first_row, values_only=True)
    return [row for row in rows if any(value is not None for value in row)]


def check(label, expected, found):
    """Compare two numbers and display the result."""
    ok = abs(expected - found) < 1e-6
    print(f"{'OK ' if ok else 'ERROR'} {label}: expected {expected:.4f}, workbook {found:.4f}")
    return ok


def exercise_1():
    rows = sheet_rows("exercise_1_beetles.xlsx", "Sheet1", 4)[:17]
    average = sum(row[1] for row in rows) / len(rows)
    expected = sum(row[1] > average for row in rows)
    found = sum(row[2] == "LONG" for row in rows)
    return [check("Exercise 1, number of LONG beetles", expected, found)]


def exercise_2():
    data = pd.read_excel(FOLDER / "exercise_2_holidays.xlsx", sheet_name="Source Data", header=2)
    selected = data[(data["Travel Method"] == "Plane") & data["Resort Name"].str.startswith("S")]
    total = sheet_rows("exercise_2_holidays.xlsx", "Pivot", 1)[-1]
    return [
        check("Exercise 2, number of holidays", 3, len(selected)),
        check("Exercise 2, average price", selected["Price"].mean(), total[1]),
    ]


def films():
    data = pd.read_excel(FOLDER / "Filming over.xlsx", sheet_name="Films", keep_default_na=False)
    results = []
    for sheet, column, selection in [
        ("Nominations", "Nominations", data),
        ("Oscar wins", "Oscar Wins", data[data["Country"].isin(["Australia", "New Zealand"])]),
    ]:
        expected = selection.groupby(selection["Certificate"].astype(str))[column].mean()
        rows = sheet_rows("Filming over.xlsx", sheet, 5)
        for certificate, value in rows[:-1]:
            results.append(check(f"{sheet}, certificate {certificate}", expected[str(certificate)], value))
        results.append(check(f"{sheet}, grand total", selection[column].mean(), rows[-1][1]))
    return results


def exercise_4():
    data = pd.read_excel(FOLDER / "exercise_4_properties.xlsx", sheet_name="Properties", header=2, keep_default_na=False)
    urban = data[data["Location"].isin(["Town", "Village"])]
    rows = sheet_rows("exercise_4_properties.xlsx", "Gardens by area", 4)
    sizes = rows[0]
    found = dict(zip(sizes, next(row for row in rows if row[0] == "Urban")))
    return [
        check(f"Exercise 4, urban, {size} garden", (urban["Garden Size"] == size).mean(), found[size] or 0)
        for size in ["Large", "Medium", "Small", "None"]
    ]


if __name__ == "__main__":
    all_results = exercise_1() + exercise_2() + films() + exercise_4()
    print(f"\n{sum(all_results)} checks passed out of {len(all_results)}")
