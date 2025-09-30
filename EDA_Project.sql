#Approaching problems
-- Step 1 Remove Duplicates
-- Step 2 Standardize the Data
-- Step 3 Look at null values
-- Step 4 Remove any columns

CREATE TABLE layoffs_staging LIKE layoffs;
SELECT * FROM layoffs_staging;

INSERT layoffs_staging
SELECT * FROM layoffs;

#creating 
SELECT *,
ROW_NUMBER() OVER(
PARTITION BY company, industry, total_laid_off, percentage_laid_off, 'date') as row_num
FROM layoffs_staging;

#filter where row number is > 2, meaning it is a duplicate
With duplicate_cte AS

(SELECT *,
ROW_NUMBER() OVER(
PARTITION BY company, industry, total_laid_off, percentage_laid_off, 'date') as row_num
FROM layoffs_staging)
SELECT * 
FROM duplicate_cte
WHERE row_num > 1;

SELECT * FROM layoffs_staging
WHERE company = 'Oyster';

#need to do partition by over all columns
With duplicate_cte AS

(SELECT *,
ROW_NUMBER() OVER(
PARTITION BY company, industry, total_laid_off, percentage_laid_off, 'date', stage, country, funds_raised_millions) as row_num
FROM layoffs_staging)
SELECT * 
FROM duplicate_cte
WHERE row_num > 1;

SELECT * FROM layoffs_staging
WHERE company = 'Oyster';

CREATE TABLE layoffs_3
LIKE layoffs_staging;


CREATE TABLE `layoffs_staging2` (
  `company` text,
  `location` text,
  `industry` text,
  `total_laid_off` int DEFAULT NULL,
  `percentage_laid_off` text,
  `date` text,
  `stage` text,
  `country` text,
  `funds_raised_millions` int DEFAULT NULL,
  `row_num` INT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;


INSERT INTO layoffs_staging2
SELECT *,
ROW_NUMBER() OVER(
PARTITION BY company, industry, total_laid_off, percentage_laid_off, 'date', stage, country, funds_raised_millions) as row_num
FROM layoffs_staging;

#Deleting from table
DELETE FROM layoffs_staging2
WHERE row_num >1;

SELECT * FROM layoffs_staging2; 


-- Standardizing Data

SELECT DISTINCT (company)
FROM layoffs_staging2;

UPDATE layoffs_staging2
SET company = TRIM(company); 

SELECT DISTINCT industry
FROM layoffs_staging2
#first col 
ORDER BY 1   ;
#crypto grouped together here not here multiple time

#this would be code to fix uit tho
SELECT *
FROM layoffs_staging2
WHERE industry LIKE 'Crypto%';

UPDATE layoffs_staging2 
SET industry = 'Crypto'
WHERE industry LIKE 'Crypto%';

SELECT DISTINCT location
FROM layoffs_staging2
ORDER BY 1;

SELECT DISTINCT country
FROM layoffs_staging2
ORDER BY 1;

#update to remove period from US

UPDATE layoffs_staging2
SET country = 'United States'
WHERE country LIKE ;

#use Trim(trailing)
SELECT DISTINCT country, TRIM(trailing '.' FROM country)
FROM layoffs_staging2
ORDER BY 1;

#THIS ONE
UPDATE layoffs_staging2
SET country = TRIM(trailing '.' FROM country)
FROM layoffs_staging2
WHERE country LIKE 'United States%';

#TIME SERIES
SELECT `date`
STR_TO_DATE(`date`, '%m/%d/%Y')
FROM layoffs_staging2; 

UPDATE layoffs_staging2
SET `date` = STR_TO_DATE(`date`, '%m/%d/%Y');

SELECT * from layoffs_staging2;

#change datatype of table
ALTER TABLE layoffs_staging2 
MODIFY COLUMN `date` DATE;


SELECT * FROM layoffs_staging2
WHERE total_laid_off IS NULL;

SELECT * FROM layoffs_staging2
WHERE total_laid_off IS NULL AND percentage_laid_off IS NULL;



SELECT DISTINCT industry FROM layoffs_staging2;

SELECT DISTINCT industry FROM layoffs_staging2
WHERE industry IS NULL or industry = '';

SELECT * FROM layoffs_staging2
WHERE company = 'Airbnb';

#JOINtable to itself
SELECT * FROM layoffs_staging2 t1
JOIN layoffs_staging2 t2
	ON t1.company = t2.company
    AND t1.location = t2.location
WHERE (t1.industry IS NULL or t1.industry = '')
AND t2.industry is NOT NULL;

UPDATE layoffs_staging2 t1
JOIN layoffs_staging2 t2
	ON t1.company = t2.company
SET t1.industry = t2.industry
WHERE (t1.industry IS NULL or t1.industry = '')
AND t2.industry is NOT NULL;


#TRIES THIS after 3:24:00, around 26 min



SELECT * FROM layoffs_staging2
WHERE total_laid_off IS NULL AND percentage_laid_off IS NULL;

DELETE FROM layoffs_staging2
WHERE total_laid_off IS NULL AND percentage_laid_off IS NULL;

SELECT * FROM layoffs_staging2;

ALTER TABLE layoffs_staging2
DROP COLUMN row_num;



-- EDA project
SELECT MAX(total_laid_off), MAX(percentage_laid_off)
FROM layoffs_staging2;

#which companies went completly under
SELECT * FROM layoffs_staging2
WHERE percentage_laid_off = 1
ORDER BY funds_raised_millions;

#how much laid off by company
SELECT company, SUM(total_laid_off)
FROM layoffs_staging2
GROUP BY company
ORDER BY 2 DESC;

#date range of layoffs
SELECT MIN(`date`), MAX(`date`)
FROM layoffs_staging2;

#which industry got hit the hardest
SELECT industry, SUM(total_laid_off)
FROM layoffs_staging2
GROUP BY industry
ORDER BY 2 DESC;

#Which countries most affected?
SELECT country, SUM(total_laid_off)
FROM layoffs_staging2
GROUP BY country
ORDER BY 2 DESC;

#order by year
SELECT YEAR(`date`), SUM(total_laid_off)
FROM layoffs_staging2
GROUP BY YEAR(`date`)
#most recent year reported
ORDER BY 1 DESC;


#seeing by stage/status of company
SELECT stage, SUM(total_laid_off)
FROM layoffs_staging2
GROUP BY stage
ORDER BY 1 DESC;

#checking percent laid off - not useful
SELECT company, SUM(percentage_laid_off)
FROM layoffs_staging2
GROUP BY company
ORDER BY 1 DESC;


SELECT SUBSTRING(`date`, 6,2) as `MONTH`, SUM(total_laid_off)
FROM layoffs_staging2
GROUP BY `MONTH`;


#Rolling total of layoffs done as a CTE
#need to write as substring instead of `month`
SELECT SUBSTRING(`date`, 1,7) as `MONTH`, SUM(total_laid_off)
FROM layoffs_staging2
WHERE SUBSTRING(`date`, 1,7) IS NOT NULL
GROUP BY `MONTH`
ORDER BY 1 ASC;

#Rolling Total CTE
WITH Rolling_Total AS
(
SELECT SUBSTRING(`date`, 1,7) as `MONTH`, SUM(total_laid_off) as total_off
FROM layoffs_staging2
WHERE SUBSTRING(`date`, 1,7) IS NOT NULL
GROUP BY `MONTH`
ORDER BY 1 ASC
)
SELECT `MONTH`, total_off, SUM(total_off) OVER(ORDER BY `MONTH`) AS rolling_total
FROM Rolling_Total;

#laid off per company and year
SELECT company,YEAR(`date`), SUM(total_laid_off)
FROM layoffs_staging2
GROUP BY company, YEAR(`date`)
ORDER BY company ASC;

#Company
WITH Company_Year(company, years, total_laid_off) AS
(SELECT company,YEAR(`date`), SUM(total_laid_off)
FROM layoffs_staging2
GROUP BY company, YEAR(`date`)
)
SELECT *, DENSE_RANK () OVER (PARTITION BY years ORDER BY total_laid_off DESC) as Ranking
FROM Company_Year
WHERE years is NOT NULL
ORDER BY Ranking ASC;

#Filter rank by top 5 companies yearly
WITH Company_Year(company, years, total_laid_off) AS
(SELECT company,YEAR(`date`), SUM(total_laid_off)
FROM layoffs_staging2
GROUP BY company, YEAR(`date`)
), Company_Year_Rank AS 
(SELECT *, DENSE_RANK () OVER (PARTITION BY years ORDER BY total_laid_off DESC) AS Ranking
FROM Company_Year
WHERE years is NOT NULL)

Select * FROM Company_Year_Rank
WHERE Ranking <= 5;


