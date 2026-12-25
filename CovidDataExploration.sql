/*
COVID Data Exploration
By: Jaini Shah

Manager question: Where was the risk highest, how did India compare,
and how did vaccination change the picture?

How to use this file in SSMS:
Select one comment + query block with the mouse, then click Execute.
Only the selected query runs.
*/

-- Task 1: Understand the data
-- CovidDeaths and CovidVaccinations were imported into bootcamppractice,
-- 85,171 rows each. Key columns chosen: location, date, total_cases,
-- total_deaths, new_cases, total_vaccinations.
SELECT *
FROM CovidDeaths
ORDER BY location, date;


-- Task 2: How deadly was COVID in India over time?
-- Death percentage = (total_deaths / total_cases) * 100
-- Insight: mild at the start of 2020, rose to about 3%, dropped,
-- rose again, then fell to about 1% in 2021.
SELECT location, date, total_cases, total_deaths,
       (total_deaths / total_cases) * 100 AS DeathPercentage
FROM CovidDeaths
WHERE location LIKE '%INDIA%'
ORDER BY date;


-- Task 2b: Prove India's highest death percentage, with its date
-- MAX() gives the highest number but loses the date row.
-- TOP 1 with ORDER BY ... DESC keeps the number and date together.
-- Result: 3.60% on 12 April 2020, early when cases were still small.
WITH maxcte AS (
    SELECT location, date, total_cases, total_deaths,
           (total_deaths / total_cases) * 100 AS DeathPercentage
    FROM CovidDeaths
    WHERE location LIKE '%INDIA%'
)
SELECT TOP 1 date, DeathPercentage
FROM maxcte
ORDER BY DeathPercentage DESC;


-- Task 3: Which countries were hit hardest by infection
-- compared to their population?
-- Formula: (total_cases / population) * 100
-- One row per country, highest first.
SELECT location, population,
       MAX(total_cases) AS HighestInfectionCount,
       MAX(total_cases / population) * 100 AS InfectedPercentage
FROM CovidDeaths
GROUP BY location, population
ORDER BY InfectedPercentage DESC;
-- Insight (Jaini, 20 Dec 2026): Czechia has far more cases
-- (about 1.63 million), but its population is much larger.
-- Andorra was highest by percentage: 17.13% infected
-- (13,232 cases, population 77,265).
-- Percentage against population beats raw case numbers.


-- Task 4: Which countries had the most deaths vs population?
-- Is it the same list as Task 3? Why or why not?
-- Trap found: total_deaths was imported as text, so
-- MAX(total_deaths) showed 99 for Czechia -- the biggest
-- text, not the biggest number. CAST to INT first, in both places.
SELECT TOP 3 location,
       MAX(CAST(total_deaths AS INT)) AS peopledied,
       MAX(CAST(total_deaths AS INT) / population) * 100 AS deathpercentage,
       MAX(population) AS maxpopulation
FROM CovidDeaths
GROUP BY location
ORDER BY deathpercentage DESC;
-- Result: Hungary 0.285%, Czechia 0.273% (29,267 deaths, not 99),
-- San Marino 0.265%.
-- Insight (Jaini, 20 Dec 2026): the lists differ -- only Czechia
-- is in both. Vaccination timing may be one reason; age of
-- population, healthcare and reporting differences can also matter.
-- Infection spread is not the same as death risk.


-- Task 5: How did continents compare on deaths?
-- Trap: GROUP BY continent with MAX(total_deaths) gives the biggest
-- country in each continent, not the continent total.
-- True totals are ready-made rows where continent IS NULL and
-- location holds the continent name.
SELECT location,
       MAX(CAST(total_deaths AS INT)) AS peopledied
FROM CovidDeaths
WHERE continent IS NULL
GROUP BY location
ORDER BY peopledied DESC;
-- Result: World 3,180,238; Europe 1,016,750; North America 847,942;
-- European Union 688,896; South America 672,415; Asia 520,286;
-- Africa 121,784; Oceania 1,046; International 15.
-- Insight: Europe had the highest continent death total.
-- World and European Union are extra total rows, not continents.

-- Task 6: Vaccination rollout — rolling people vaccinated
-- JOIN deaths + vaccinations on location and date.
-- Rolling total per country, then percentage of population.
WITH PopVsVac AS (
    SELECT dea.continent, dea.location, dea.date, dea.population,
           vac.new_vaccinations,
           SUM(CAST(vac.new_vaccinations AS BIGINT)) OVER (
               PARTITION BY dea.location
               ORDER BY dea.date
           ) AS RollingPeopleVaccinated
    FROM CovidDeaths dea
    JOIN CovidVaccinations vac
      ON dea.location = vac.location
     AND dea.date = vac.date
    WHERE dea.continent IS NOT NULL
)
SELECT *, (RollingPeopleVaccinated / population) * 100 AS PercentVaccinated
FROM PopVsVac
ORDER BY location, date;
-- Insight to add after running: which countries reached high
-- PercentVaccinated earliest, and how India compared.
