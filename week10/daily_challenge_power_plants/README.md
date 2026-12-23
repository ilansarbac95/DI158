# Global power plants with NumPy, Pandas and Matplotlib

Notebook: `global_power_plants.ipynb`. Data: Global Power Plant Database v1.3, World Resources Institute.

## Key insights

1. **The world capacity still depends on fossil fuels:** coal (34%) and gas (26%) represent 60% of the capacity of the database.
2. **Number and capacity are two different things:** solar has the most plants (10,665) but only 3% of the capacity. 195 nuclear plants give 7%.
3. **China and the United States** have by far the largest capacities (1,415 and 1,205 GW).
4. **Quality of the data:** the United Kingdom has more plants than Brazil or France, partly because small plants are recorded in some countries and not in others. Comparing the number of plants between countries is risky.

**Role of the libraries:** Pandas loads, filters and groups the data; NumPy calculates the percentiles, the rolling average, the matrix product, the eigenvalues, the complex filter and the logarithmic bins; Matplotlib and Seaborn display the results.
