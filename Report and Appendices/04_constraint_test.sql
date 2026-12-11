-- =====================================================================
-- Проверка ограничений целостности базы данных учета успеваемости
-- СУБД: PostgreSQL 18, клиент: pgAdmin 4
--
-- Порядок выполнения: после 01_schema.sql и 02_seed.sql,
-- до запросов из 03_queries.sql.
--
-- Каждая команда ниже ДОЛЖНА завершиться ошибкой: это доказывает,
-- что ограничение не пропускает некорректные данные
-- Команда с ошибкой ничего не записывает в базу
--
-- Команды выполнялись ПО ОДНОЙ: выделялась команда + Execute script (F5)
--
-- Результаты выполнения приведены в отчете (подраздел 4.3 Раздела 4).
-- =====================================================================


-- 1. Оценка вне диапазона 1–5 (CHECK), ввод оценки 6 баллов
INSERT INTO grades (enrollment_id, teacher_id, grade_value)
SELECT enrollment_id, teacher_id, 6 FROM grades LIMIT 1;


-- 2. Ввод данных о новом студенте с уже существующим email (UNIQUE)
INSERT INTO students (last_name, first_name, birth_date, email, group_id, enrollment_date)
VALUES ('Тест', 'Тест', '2006-01-01', 'orlova.m@student.edu', 1, '2024-09-01');


-- 3. Неверный формат телефона (CHECK)
UPDATE teachers SET phone = '8-916-123' WHERE teacher_id = 2;


-- 4. Повторная запись студента на тот же курс (UNIQUE)
INSERT INTO enrollments (student_id, course_id) VALUES (1, 1);


-- 5. Второй экзамен по одной записи на курс (частичный UNIQUE-индекс)
INSERT INTO grades (enrollment_id, teacher_id, grade_value, grade_type, grade_date)
SELECT enrollment_id, teacher_id, 5, 'exam', grade_date
FROM grades WHERE grade_type = 'exam' LIMIT 1;


-- 6. Оценку ставит преподаватель, не ведущий курс (триггер trg_check_grade_teacher)
INSERT INTO grades (enrollment_id, teacher_id, grade_value)
SELECT e.enrollment_id, 4, 5
FROM enrollments e JOIN courses c USING (course_id)
WHERE c.teacher_id <> 4 LIMIT 1;


-- 7. Удаление предмета, по которому есть курсы, без подготовки (RESTRICT)
DELETE FROM subjects WHERE name = 'Экономика';


-- 8. Повторный ввод студента без отчества (UNIQUE NULLS NOT DISTINCT)
INSERT INTO students (last_name, first_name, birth_date, email, group_id, enrollment_date)
VALUES ('Тестов', 'Иван', '2006-05-05', 'testov1@student.edu', 1, '2024-09-01'),
       ('Тестов', 'Иван', '2006-05-05', 'testov2@student.edu', 1, '2024-09-01');


-- 9. Повторный ввод преподавателя без отчества (UNIQUE NULLS NOT DISTINCT)
INSERT INTO teachers (last_name, first_name, birth_date, email)
VALUES ('Тестова', 'Анна', '1985-03-03', 't1@univ.edu'),
       ('Тестова', 'Анна', '1985-03-03', 't2@univ.edu');
