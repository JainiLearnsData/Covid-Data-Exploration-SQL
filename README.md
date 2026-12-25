COVID-19 Data Exploration in SQL 

By: Jaini Shah

The question

Leadership wants a COVID briefing:
where was the risk highest, how did India compare, and how did vaccination change the picture? This project answers those questions with SQL, one query at a time, and turns each result into a clear insight.


Data

Two tables imported into SQL Server (bootcamppractice), 85,171 rows each:
CovidDeaths
CovidVaccinations

Key columns used so far: location, date, total_cases, total_deaths, new_cases, total_vaccinations.


The queries are in CovidDataExploration.sql,

written comment-then-query so each block can be selected and run on its own in SSMS.


Finding 1 — How deadly was COVID in India over time?

Death percentage = (total_deaths / total_cases) * 100
SELECT location, date, total_cases, total_deaths,
       (total_deaths / total_cases) * 100 AS DeathPercentage
FROM CovidDeaths
WHERE location LIKE '%INDIA%'
ORDER BY date;

Insight: India's death percentage was mild at the start of 2020, rose to about 3%, dropped, rose again, then fell to about 1% in 2021.


Finding 2 — Proving the peak, with its date

MAX(DeathPercentage) gives the highest number, but not the date it happened. A CTE with TOP 1 ... ORDER BY ... DESC keeps the whole row:
WITH maxcte AS (
    SELECT location, date, total_cases, total_deaths,
           (total_deaths / total_cases) * 100 AS DeathPercentage
    FROM CovidDeaths
    WHERE location LIKE '%INDIA%'
)
SELECT TOP 1 date, DeathPercentage
FROM maxcte
ORDER BY DeathPercentage DESC;

Result: India's highest death percentage was 3.60% on 12 April 2020 — early in the pandemic, when total cases were still small. A high percentage early does not mean the most deaths; it means deaths were high relative to the small number of confirmed cases then.


Finding 3 — Which countries were hit hardest by infection, compared to their population?

Infected percentage = (total_cases / population) * 100, one row per country, highest first:

SELECT location, population,
       MAX(total_cases) AS HighestInfectionCount,
       MAX(total_cases / population) * 100 AS InfectedPercentage
FROM CovidDeaths
GROUP BY location, population
ORDER BY InfectedPercentage DESC;

Result: Andorra was highest at 17.13% infected (13,232 cases, population 77,265).

Insight: Czechia has far more cases — about 1.63 million — but its population is much larger, so its percentage is lower. Percentage against population beats raw case numbers when comparing how hard a country was hit.


Finding 4 — Which countries had the most deaths vs population? Is it the same list?

SELECT TOP 3 location,
       MAX(CAST(total_deaths AS INT)) AS peopledied,
       MAX(CAST(total_deaths AS INT) / population) * 100 AS deathpercentage,
       MAX(population) AS maxpopulation
FROM CovidDeaths
GROUP BY location
ORDER BY deathpercentage DESC;

Result: Hungary 0.285%, Czechia 0.273% (29,267 deaths), San Marino 0.265%.

Insight: It is not the same list as Finding 3 — only Czechia is in both. Vaccination timing may be one reason; age of population, healthcare and reporting differences can also matter. Infection spread is not the same as death risk.


What I learned

ORDER BY 1, 5 sorts by column position — if column 5 is not the date, dates come out jumbled. Order by the column you mean.

A CTE is WITH name AS ( query ) followed by an outer SELECT. BEGIN/END belongs to stored procedures, not CTEs.

MAX() collapses rows into one number and loses the row it came from.
TOP 1 with ORDER BY ... DESC keeps the number and its date together.
In a GROUP BY query, every column outside an aggregate must be grouped. Bare total_cases and population inside a percentage caused an error until they were wrapped in MAX(...) / grouped.
A column imported as text breaks MAX(): Czechia's deaths first showed as 99, the biggest text, not the biggest number. CAST(total_deaths AS INT) first, in both places it is used, fixed it to 29,267.
Continent totals hide in rows where continent IS NULL and location is the continent name.
Nested functions each need their own closing bracket: in MAX(CAST(total_deaths AS INT)), the inner ) closes CAST and the outer ) closes MAX.


Finding 5 — How did continents compare on deaths?

Trap: GROUP BY continent with MAX(total_deaths) gives the biggest country in each continent, not the continent total. True totals are ready-made rows where continent IS NULL and location holds the continent name:

SELECT location,
       MAX(CAST(total_deaths AS INT)) AS peopledied
FROM CovidDeaths
WHERE continent IS NULL
GROUP BY location
ORDER BY peopledied DESC;

Result: Europe 1,016,750; North America 847,942; South America 672,415; Asia 520,286; Africa 121,784; Oceania 1,046. World (3,180,238) and European Union (688,896) also appear — extra total rows, not continents.

Insight: Europe had the highest continent death total.

Finding 6 — Vaccination rollout

Rolling people vaccinated per country, as percentage of population, joining both tables on location and date. Full query in CovidDataExploration.sql Task 7.

Skills shown

SQL Server, SELECT/WHERE/GROUP BY/HAVING, JOIN, CTE, window functions (ROW_NUMBER, rolling SUM OVER PARTITION BY), CAST, CASE, stored procedures, data exploration, insight writing.

Final insights for leadership

Infection spread is not death risk: Andorra had highest infection share (17.13%), Hungary highest deaths vs population (0.285%); only Czechia was in both top lists.

Continents were hit very differently: Europe highest continent death total (1,016,750), Oceania lowest (1,046).

India's death percentage peaked early at 3.60% on 12 April 2020, then fell to about 1% in 2021 — early percentages need date and case-size context.


By: Jaini Shah — SQL portfolio project, AlexTheAnalyst Data Analyst Bootcamp.

