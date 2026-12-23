# Advanced Excel Techniques - Exercises XP

| Exercise | File | Content |
|---|---|---|
| 1. Beetle length | `exercise_1_beetles.xlsx` | `IF` formulas for LONG / SHORT and for the comment; the `Tests` sheet compares B4 = 5.2, 50.2 and 20.7 |
| 2. Holidays | `exercise_2_holidays.xlsx` | Pivot table: travel by plane, resort starting with S. Average price 582, based on 3 holidays (listed in `Drill-down check`) |
| 3. Oscar nominations | `Filming over.xlsx`, sheet `Nominations` | Pivot table and pivot chart by certificate, with a Genre slicer |
| 4. House search (optional) | `exercise_4_properties.xlsx` | Percentage of each garden size, for urban and non-urban properties |
| 5. Australasian films (optional) | `Filming over.xlsx`, sheets `Film statistics` and `Oscar wins` | One Country slicer controls both pivot tables (Australia and New Zealand: 15 films) |

## Main results

- **Exercise 1:** with B4 = 20.7, 7 beetles are longer than the average (6.69). With 50.2, only 2 are, because one extreme value pulls the average up.
- **Exercise 3:** U films have the highest average number of nominations (3.16), and the 12A films the lowest among the known certificates (1.27).
- **Exercise 4:** medium gardens are the most common for urban properties (46.2%), large gardens for non-urban ones (50.0%).
- **Exercise 5:** the 15 films won 1.8 Oscars on average.

## Notes

- In exercise 4, `Total Rooms` and `Area` are formula columns added to the source data, not a calculated field and a group of the pivot table. `small` was corrected to `Small`. `None` means no garden (2 flats).
- `check_results.py` recalculates the results with pandas and compares them with the workbooks: `python check_results.py`.
