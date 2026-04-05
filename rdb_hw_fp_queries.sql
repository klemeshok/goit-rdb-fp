-- 1. Завантажте дані:
--     Створіть схему pandemic у базі даних за допомогою SQL-команди.
--     Оберіть її як схему за замовчуванням за допомогою SQL-команди.
--     Імпортуйте дані за допомогою Import wizard так, як ви вже робили це у темі 3.
--     Продивіться дані, щоб бути у контексті.
-- Виконайте запит SELECT COUNT(*) FROM infectious_cases , щоб ментор міг зрозуміти, скільки записів ви завантажили у базу даних із файла.

CREATE SCHEMA pandemic;

USE pandemic;

SELECT COUNT(*) FROM infectious_cases;


-- 2. Нормалізуйте таблицю infectious_cases до 3ї нормальної форми. Збережіть у цій же схемі дві таблиці з нормалізованими даними.
-- Як бачите, атрибути Entity та Code постійно повторюються. Позбудьтеся цього за допомогою нормалізації даних.

CREATE TABLE countries (
    id INT AUTO_INCREMENT PRIMARY KEY,
    Entity VARCHAR(255) UNIQUE,
    Code VARCHAR(10)
);

INSERT INTO countries (Entity, Code)
SELECT DISTINCT Entity, Code
FROM infectious_cases;

-- Використовуємо сурогатний первинний ключ (id) замість композитного (country_id + Year), оскільки це є загальноприйнятою найкращою практикою, 
-- яка значно спрощує подальше створення зв'язків з іншими таблицями. Крім того, єдиний ідентифікатор забезпечує безпроблемну сумісність 
-- із сучасними ORM, які за замовчуванням очікують саме такий формат первинного ключа.

CREATE TABLE infectious_cases_normalized (
    id INT AUTO_INCREMENT PRIMARY KEY,
    country_id INT,
    Year INT,
    Number_yaws DOUBLE NULL,
    polio_cases DOUBLE NULL,
    cases_guinea_worm DOUBLE NULL,
    Number_rabies DOUBLE NULL,
    Number_malaria DOUBLE NULL,
    Number_hiv DOUBLE NULL,
    Number_tuberculosis DOUBLE NULL,
    Number_smallpox DOUBLE NULL,
    Number_cholera_cases DOUBLE NULL,
    FOREIGN KEY (country_id) REFERENCES countries(id),
    UNIQUE KEY unique_country_year (country_id, Year)
);

INSERT INTO infectious_cases_normalized (
    country_id, Year, Number_yaws, polio_cases, 
    cases_guinea_worm, Number_rabies, Number_malaria, Number_hiv, 
    Number_tuberculosis, Number_smallpox, Number_cholera_cases
)
SELECT 
    c.id, ic.Year, NULLIF(ic.Number_yaws, ''), NULLIF(ic.polio_cases, ''), 
    NULLIF(ic.cases_guinea_worm, ''), NULLIF(ic.Number_rabies, ''), NULLIF(ic.Number_malaria, ''), NULLIF(ic.Number_hiv, ''), 
    NULLIF(ic.Number_tuberculosis, ''), NULLIF(ic.Number_smallpox, ''), NULLIF(ic.Number_cholera_cases, '')
FROM infectious_cases ic
JOIN countries c ON ic.Entity = c.Entity;


-- 3. Проаналізуйте дані:
--     Для кожної унікальної комбінації Entity та Code або їх id порахуйте середнє, мінімальне, максимальне значення та суму для атрибута Number_rabies.
-- 💡 Врахуйте, що атрибут Number_rabies може містити порожні значення ‘’ — вам попередньо необхідно їх відфільтрувати.
--     Результат відсортуйте за порахованим середнім значенням у порядку спадання.
--     Оберіть тільки 10 рядків для виведення на екран.

-- Зазначимо, що ми вже позбулися значень ‘’ в атрибуті Number_rabies, змінивши тип даних з текстового на DOUBLE 
-- та відповідно заповнивши пусті рядки значеннями NULL.

SELECT c.Entity, c.Code, AVG(ic.Number_rabies) AS average_rabies, MIN(ic.Number_rabies) AS min_rabies,
    MAX(ic.Number_rabies) AS max_rabies, SUM(ic.Number_rabies) AS sum_rabies
FROM infectious_cases_normalized ic
JOIN countries c ON ic.country_id = c.id
WHERE ic.Number_rabies IS NOT NULL -- фільтрацію варто зробити і для оптимізації швидкості, і щоб вивести стату тільки по країнам, де вона взагалі є
GROUP BY c.Entity, c.Code
ORDER BY average_rabies DESC
LIMIT 10;


-- 4. Побудуйте колонку різниці в роках.
-- Для оригінальної або нормованої таблиці для колонки Year побудуйте з використанням вбудованих SQL-функцій:
--     атрибут, що створює дату першого січня відповідного року,
-- 💡 Наприклад, якщо атрибут містить значення ’1996’, то значення нового атрибута має бути ‘1996-01-01’.
--     атрибут, що дорівнює поточній даті,
--     атрибут, що дорівнює різниці в роках двох вищезгаданих колонок.
-- 💡 Перераховувати всі інші атрибути, такі як Number_malaria, не потрібно.

SELECT country_id, Year,
    MAKEDATE(Year, 1) AS jan1_date, CURDATE() AS today_date,
    DATEDIFF(CURDATE(), MAKEDATE(Year, 1)) / 365.25 AS years_diff
FROM infectious_cases_normalized;


-- 5. Побудуйте власну функцію.
--     Створіть і використайте функцію, що будує такий же атрибут, як і в попередньому завданні: функція має приймати на вхід значення року, 
--     а повертати різницю в роках між поточною датою та датою, створеною з атрибута року (1996 рік → ‘1996-01-01’).

DELIMITER //

CREATE FUNCTION GetYearsDifference(input_year INT)
RETURNS FLOAT
DETERMINISTIC
NO SQL
BEGIN
    RETURN DATEDIFF(CURDATE(), MAKEDATE(input_year, 1)) / 365.25;
END //

DELIMITER ;

SELECT country_id, Year, GetYearsDifference(Year) AS years_diff
FROM infectious_cases_normalized;