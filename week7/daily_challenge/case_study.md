# Daily Challenge: Real-world Data Analysis Scenarios

## Case study: measuring the real effect of the COVID-19 vaccine in Israel (2021)

### 1. Context

The clinical trials of the Pfizer-BioNTech vaccine showed a very good protection, but under controlled conditions and with a limited number of participants. When mass vaccination started, one question was still open: **does the vaccine protect as well in real life**, with older people, chronic diseases and a less perfect organization?

Israel was one of the first countries able to answer. Its vaccination campaign started on December 20, 2020, and its health organizations keep digital medical records. Researchers of the Clalit Research Institute and of Harvard University used these records, and published their results in the *New England Journal of Medicine* in February 2021.

### 2. The data

| Element | Detail |
|---|---|
| Source | Medical records of Clalit Health Services, the largest health organization of Israel |
| Period | December 20, 2020 to February 1, 2021 |
| Size | 596,618 vaccinated people and 596,618 unvaccinated people |
| Results studied | Infection, symptomatic disease, hospitalization, severe disease and death |

### 3. The role of data analysis

**The problem.** Comparing directly the vaccinated and the unvaccinated people would be wrong. The first people to be vaccinated were older and often more careful, so the two groups were different before the vaccine. This is a confounding effect.

**The method.**

1. **Matching:** each vaccinated person was associated with an unvaccinated person with a similar profile (demographic and clinical characteristics).
2. **Survival analysis:** the Kaplan-Meier method estimated the risk of each result over time.
3. **Effectiveness:** calculated as 1 minus the ratio of the two risks, with a 95% confidence interval.

This is close to the logic of an A/B test, but without a random assignment: the matching tries to rebuild two comparable groups.

### 4. The results

Effectiveness measured from 7 days after the second dose:

| Result | Effectiveness |
|---|---|
| Documented infection | 92% |
| Symptomatic disease | 94% |
| Hospitalization | 87% |
| Severe disease | 92% |

Between 14 and 20 days after the first dose only, the protection against symptomatic disease was 57%.

### 5. The impact

- **Confirmation:** the protection against symptomatic disease (94%) was consistent with the clinical trial, this time with more than one million people.
- **Decision support:** the difference between one dose (57%) and two doses (94%) gave health authorities a figure to explain why the second dose was important.
- **Other countries** could use these results while they were still planning their own campaign.

### 6. What would have been different without data analysis?

- The authorities would have had to rely only on the clinical trials, without knowing if the results were valid for the general population.
- A simple comparison of the case numbers could have given a false conclusion, because the two groups were different.
- The benefit of the second dose in real life would have remained uncertain for longer.

### 7. Limits

- The study is observational. The matching reduces the differences between the groups, but cannot remove those that are not recorded, such as the behaviour of each person.
- The follow-up period is short, so the study does not measure the duration of the protection or the effect on the later variants.

### 8. What I learned

The most important step was not the calculation but the **construction of the comparison**. With the same data, a direct comparison could have led to a wrong decision. For a data analyst, the first question should be "are these two groups comparable?", before "which one has the best result?".

### Sources

- Dagan N. et al., *BNT162b2 mRNA Covid-19 Vaccine in a Nationwide Mass Vaccination Setting*, New England Journal of Medicine, 2021;384:1412-1423. https://doi.org/10.1056/NEJMoa2101765
- Summary of the study: https://pubmed.ncbi.nlm.nih.gov/33626250/
- NIH Director's Blog, *Israeli Study Offers First Real-World Glimpse of COVID-19 Vaccines in Action*: https://www.nih.gov/node/236556
