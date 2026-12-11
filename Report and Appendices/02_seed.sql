-- =====================================================================
-- Файл 02_seed.sql — тестовые данные
-- Запускать после 01_schema.sql: psql -d university -f 02_seed.sql
-- Все персональные данные вымышленные
-- Данные подобраны так, чтобы каждый из 14 запросов (03_queries.sql)
-- возвращал непустой и показательный результат
-- Текущий семестр в данных — осенний 2026/2027 (01.09.2026–31.01.2027)
-- =====================================================================

-- ---------------------------------------------------------------------
-- 1. Категории предметов
-- ---------------------------------------------------------------------
INSERT INTO subject_categories (name, description) VALUES
 ('Математические',           'Математика и смежные дисциплины'),
 ('Гуманитарные',             'История, философия, языки, право, психология'),
 ('Информационные технологии','Программирование и базы данных'),
 ('Экономические',            'Экономика и управление'),
 ('Инженерные',               'Инженерная графика и смежные дисциплины');

-- ---------------------------------------------------------------------
-- 2. Предметы
-- ---------------------------------------------------------------------
INSERT INTO subjects (name, category_id, credits) VALUES
 ('Математический анализ',     1, 6),
 ('Линейная алгебра',          1, 4),
 ('Дискретная математика',     1, 4),
 ('Теория вероятностей',       1, 4),
 ('Математическая статистика', 1, 3),
 ('Методы оптимизации',        1, 3),
 ('История',                   2, 3),
 ('Философия',                 2, 3),
 ('Иностранный язык',          2, 2),
 ('Психология',                2, 2),
 ('Культурология',             2, 2),
 ('Правоведение',              2, 2),
 ('Программирование',          3, 5),
 ('Базы данных',               3, 4),
 ('Экономика',                 4, 3),
 ('Начертательная геометрия',  5, 3);   

-- ---------------------------------------------------------------------
-- 3. Преподаватели
-- ---------------------------------------------------------------------
INSERT INTO teachers (last_name, first_name, middle_name, birth_date, email, phone, academic_degree, hire_date) VALUES
 ('Петров',    'Алексей', 'Иванович',   '1975-04-12', 'petrov.ai@univ.edu',     '+79161110001', 'д.ф.-м.н.', '2005-09-01'),
 ('Волкова',   'Елена',   'Петровна',   '1980-11-03', 'volkova.ep@univ.edu',    '+79161110002', 'к.и.н.',    '2010-09-01'),
 ('Сидоров',   'Николай', 'Андреевич',  '1969-02-20', 'sidorov.na@univ.edu',    '+79161110003', 'к.психол.н.','2001-09-01'),
 ('Кузнецова', 'Ольга',   'Викторовна', '1985-07-15', 'kuznetsova.ov@univ.edu', '+79161110004', NULL,        '2012-09-01'),
 ('Смирнов',   'Дмитрий', 'Олегович',   '1988-09-30', 'smirnov.do@univ.edu',    '+79161110005', 'к.т.н.',    '2015-09-01'),
 ('Лебедев',   'Игорь',   'Семёнович',  '1965-12-01', 'lebedev.is@univ.edu',    '+79161110006', 'к.э.н.',    '1998-09-01'),
 ('Морозова',  'Анна',    'Сергеевна',  '1990-05-25', 'morozova.as@univ.edu',   '+79161110007', 'к.ф.-м.н.', '2018-09-01');

-- ---------------------------------------------------------------------
-- 4. Группы
-- ---------------------------------------------------------------------
INSERT INTO student_groups (group_code, enrollment_year) VALUES
 ('ИТ-24-1', 2024),
 ('ИТ-24-2', 2024),
 ('ЭК-24-1', 2024),
 ('ИТ-25-1', 2025);

-- ---------------------------------------------------------------------
-- 5. Студенты (по 6 в группе)
-- ---------------------------------------------------------------------
INSERT INTO students (last_name, first_name, middle_name, birth_date, email, phone, address, group_id, enrollment_date) VALUES
 -- ИТ-24-1
 ('Орлова',    'Мария',    'Андреевна',    '2006-03-14', 'orlova.m@student.edu',     '+79250000001', 'Москва, ул. Ленина, 1',        1, '2024-09-01'),
 ('Иванов',    'Пётр',     'Сергеевич',    '2006-05-02', 'ivanov.p@student.edu',     '+79250000002', 'Москва, ул. Мира, 5',          1, '2024-09-01'),
 ('Смирнова',  'Дарья',    'Олеговна',     '2005-12-21', 'smirnova.d@student.edu',   '+79250000003', 'Москва, пр. Вернадского, 12',  1, '2024-09-01'),
 ('Фёдоров',   'Илья',     'Максимович',   '2006-08-09', 'fedorov.i@student.edu',    '+79250000004', 'Химки, ул. Победы, 3',         1, '2024-09-01'),
 ('Козлова',   'Анастасия','Игоревна',     '2006-01-30', 'kozlova.a@student.edu',    '+79250000005', 'Москва, ул. Тверская, 20',     1, '2024-09-01'),
 ('Новиков',   'Георгий',  'Павлович',     '2005-10-11', 'novikov.g@student.edu',    '+79250000006', 'Москва, ул. Арбат, 7',         1, '2024-09-01'),
 -- ИТ-24-2
 ('Морозов',   'Егор',     'Дмитриевич',   '2006-02-17', 'morozov.e@student.edu',    '+79250000007', 'Москва, ул. Садовая, 9',       2, '2024-09-01'),
 ('Павлова',   'Ксения',   'Алексеевна',   '2006-06-23', 'pavlova.k@student.edu',    '+79250000008', 'Люберцы, ул. Октябрьская, 4',  2, '2024-09-01'),
 ('Соколов',   'Максим',   'Ильич',        '2005-11-05', 'sokolov.m@student.edu',    '+79250000009', 'Москва, ул. Профсоюзная, 30',  2, '2024-09-01'),
 ('Попова',    'Алина',    'Романовна',    '2006-04-28', 'popova.a@student.edu',     '+79250000010', 'Москва, ул. Лесная, 2',        2, '2024-09-01'),
 ('Лебедев',   'Тимофей',  'Андреевич',    '2006-09-12', 'lebedev.t@student.edu',    '+79250000011', 'Мытищи, ул. Колпакова, 15',    2, '2024-09-01'),
 ('Егорова',   'Полина',   'Викторовна',   '2006-07-07', 'egorova.p@student.edu',    '+79250000012', 'Москва, ул. Пушкина, 10',      2, '2024-09-01'),
 -- ЭК-24-1
 ('Белов',     'Кирилл',   'Сергеевич',    '2006-03-03', 'belov.k@student.edu',      '+79250000013', 'Москва, ул. Строителей, 25',   3, '2024-09-01'),
 ('Васильева', 'Софья',    'Денисовна',    '2006-10-19', 'vasilyeva.s@student.edu',  '+79250000014', 'Москва, ул. Гагарина, 8',      3, '2024-09-01'),
 ('Зайцев',    'Роман',    'Евгеньевич',   '2005-09-27', 'zaytsev.r@student.edu',    '+79250000015', 'Красногорск, ул. Ленина, 40',  3, '2024-09-01'),
 ('Голубева',  'Виктория', 'Ивановна',     '2006-12-01', 'golubeva.v@student.edu',   '+79250000016', 'Москва, ул. Новая, 11',        3, '2024-09-01'),
 ('Виноградов','Артём',    'Олегович',     '2006-05-16', 'vinogradov.a@student.edu', '+79250000017', 'Москва, ул. Южная, 6',         3, '2024-09-01'),
 ('Богданова', 'Елизавета','Петровна',     '2006-02-08', 'bogdanova.e@student.edu',  '+79250000018', 'Москва, ул. Северная, 14',     3, '2024-09-01'),
 -- ИТ-25-1
 ('Ковалёв',   'Артём',    'Николаевич',   '2007-04-04', 'kovalev.a@student.edu',    '+79250000019', 'Москва, ул. Школьная, 3',      4, '2025-09-01'),
 ('Михайлова', 'Ева',      'Сергеевна',    '2007-08-14', 'mikhaylova.e@student.edu', '+79250000020', 'Москва, ул. Цветочная, 17',    4, '2025-09-01'),
 ('Николаев',  'Даниил',   'Артёмович',    '2007-01-22', 'nikolaev.d@student.edu',   '+79250000021', 'Одинцово, ул. Маршала, 9',     4, '2025-09-01'),
 ('Захарова',  'Вероника', 'Андреевна',    '2007-06-30', 'zakharova.v@student.edu',  '+79250000022', 'Москва, ул. Речная, 21',       4, '2025-09-01'),
 ('Степанов',  'Марк',     'Игоревич',     '2006-11-13', 'stepanov.m@student.edu',   '+79250000023', 'Москва, ул. Полевая, 2',       4, '2025-09-01'),
 ('Яковлева',  'Алиса',    'Дмитриевна',   '2007-03-09', 'yakovleva.a@student.edu',  '+79250000024', 'Москва, ул. Зелёная, 5',       4, '2025-09-01');

-- ---------------------------------------------------------------------
-- 6. Семестры: осенний (01.09–31.01) и весенний (01.02–30.06)
-- ---------------------------------------------------------------------
INSERT INTO semesters (academic_year, term, start_date, end_date) VALUES
 (2024, 1, '2024-09-01', '2025-01-31'),
 (2024, 2, '2025-02-01', '2025-06-30'),
 (2025, 1, '2025-09-01', '2026-01-31'),
 (2025, 2, '2026-02-01', '2026-06-30'),
 (2026, 1, '2026-09-01', '2027-01-31');   -- текущий семестр

-- ---------------------------------------------------------------------
-- 7. Курсы по учебному плану
--    sem_no — номер семестра обучения группы (1, 2, 3 ...)
--    Номер вычисляется как (учебный год − год набора) × 2 + term
--    Для одного предмета в разных группах могут быть разные
--    преподаватели (Матанализ в ИТ-24-2 ведет Морозова) — это нужно
--    для сравнения групп и методик в запросе 10
-- ---------------------------------------------------------------------
WITH plan(sem_no, subject_name, teacher_email, only_group) AS (
    VALUES
    (1, 'Математический анализ',     'petrov.ai@univ.edu',     NULL),
    (1, 'Линейная алгебра',          'petrov.ai@univ.edu',     NULL),
    (1, 'История',                   'volkova.ep@univ.edu',    NULL),
    (1, 'Иностранный язык',          'kuznetsova.ov@univ.edu', NULL),
    (1, 'Начертательная геометрия',  'lebedev.is@univ.edu',    NULL),
    (2, 'Дискретная математика',     'petrov.ai@univ.edu',     NULL),
    (2, 'Философия',                 'volkova.ep@univ.edu',    NULL),
    (2, 'Программирование',          'smirnov.do@univ.edu',    NULL),
    (2, 'Иностранный язык',          'kuznetsova.ov@univ.edu', NULL),
    (3, 'Теория вероятностей',       'petrov.ai@univ.edu',     NULL),
    (3, 'Психология',                'sidorov.na@univ.edu',    NULL),
    (3, 'Базы данных',               'smirnov.do@univ.edu',    NULL),
    (3, 'Экономика',                 'lebedev.is@univ.edu',    NULL),
    (4, 'Математическая статистика', 'morozova.as@univ.edu',   NULL),
    (4, 'Культурология',             'sidorov.na@univ.edu',    NULL),
    (4, 'Иностранный язык',          'kuznetsova.ov@univ.edu', NULL),
    (5, 'Методы оптимизации',        'petrov.ai@univ.edu',     NULL),
    (5, 'Правоведение',              'volkova.ep@univ.edu',    NULL),
    (5, 'Программирование',          'smirnov.do@univ.edu',    NULL)
)
INSERT INTO courses (subject_id, teacher_id, group_id, semester_id)
SELECT sb.subject_id,
       -- в группе ИТ-24-2 матанализ ведет другой преподаватель
       CASE WHEN g.group_code = 'ИТ-24-2' AND sb.name = 'Математический анализ'
            THEN (SELECT teacher_id FROM teachers WHERE email = 'morozova.as@univ.edu')
            ELSE t.teacher_id END,
       g.group_id,
       s.semester_id
FROM plan p
JOIN subjects       sb ON sb.name  = p.subject_name
JOIN teachers       t  ON t.email  = p.teacher_email
JOIN semesters      s  ON TRUE
JOIN student_groups g  ON (s.academic_year - g.enrollment_year) * 2 + s.term = p.sem_no
WHERE s.academic_year >= g.enrollment_year
  -- начертательная геометрия читалась только набору 2024 года, затем ее исключили
  AND NOT (p.subject_name = 'Начертательная геометрия' AND g.enrollment_year > 2024);

-- ---------------------------------------------------------------------
-- 8. Записи на курсы: каждый студент проходит все курсы своей группы
-- ---------------------------------------------------------------------
INSERT INTO enrollments (student_id, course_id, enrolled_at)
SELECT st.student_id, c.course_id, s.start_date
FROM students st
JOIN courses   c ON c.group_id = st.group_id
JOIN semesters s ON s.semester_id = c.semester_id;

-- ---------------------------------------------------------------------
-- 9. Оценки
--    Прошедшие семестры: 2 текущие оценки + 1 экзамен
--    Текущий семестр: 3 текущие оценки (экзамены еще не сданы)
--    Значение оценки вычисляется детерминированной формулой, поэтому
--    данные одинаковы при каждом запуске 
-- ---------------------------------------------------------------------
WITH base AS (
    SELECT e.enrollment_id, e.student_id, c.course_id, c.teacher_id,
           g.group_code, s.start_date, s.end_date,
           (s.end_date < DATE '2026-09-01') AS is_past
    FROM enrollments e
    JOIN courses        c ON c.course_id   = e.course_id
    JOIN semesters      s ON s.semester_id = c.semester_id
    JOIN student_groups g ON g.group_id    = c.group_id
),
slots AS (
    SELECT b.*, k FROM base b CROSS JOIN generate_series(0, 2) AS k
),
calc AS (
    SELECT *,
           (student_id * 37 + course_id * 11 + k * 7) % 10 AS v
    FROM slots
)
INSERT INTO grades (enrollment_id, teacher_id, grade_value, grade_type, grade_date)
SELECT enrollment_id,
       teacher_id,
       GREATEST(2, LEAST(5,
             CASE WHEN v < 1 THEN 2 WHEN v < 4 THEN 3 WHEN v < 7 THEN 4 ELSE 5 END
             + CASE student_id % 4 WHEN 0 THEN 1 WHEN 3 THEN -1 ELSE 0 END
             + CASE WHEN group_code = 'ИТ-24-1' AND v BETWEEN 1 AND 3 THEN 1 ELSE 0 END)),
       CASE WHEN is_past AND k = 2 THEN 'exam' ELSE 'current' END,
       CASE
         WHEN is_past AND k = 2 THEN end_date - 10    
         WHEN is_past           THEN start_date + 30 + k * 40
         ELSE DATE '2026-09-25' + k * 28
       END
FROM calc;

UPDATE grades SET grade_value = 5
WHERE enrollment_id IN (
    SELECT e.enrollment_id FROM enrollments e
    JOIN students st ON st.student_id = e.student_id
    WHERE st.email IN ('orlova.m@student.edu', 'kovalev.a@student.edu'));

UPDATE grades g SET grade_value = CASE sc.name WHEN 'Математические' THEN 5 ELSE 2 END
FROM enrollments e
JOIN students st           ON st.student_id = e.student_id
JOIN courses c             ON c.course_id   = e.course_id
JOIN subjects sb           ON sb.subject_id = c.subject_id
JOIN subject_categories sc ON sc.category_id = sb.category_id
WHERE g.enrollment_id = e.enrollment_id
  AND st.email = 'belov.k@student.edu'
  AND sc.name IN ('Математические', 'Гуманитарные');

UPDATE grades g SET grade_value = 2, comment = 'Контрольная работа'
FROM enrollments e
JOIN students st ON st.student_id = e.student_id
JOIN courses c   ON c.course_id   = e.course_id
JOIN subjects sb ON sb.subject_id = c.subject_id
JOIN student_groups gr ON gr.group_id = st.group_id
WHERE g.enrollment_id = e.enrollment_id
  AND sb.name = 'Методы оптимизации'
  AND gr.group_code = 'ЭК-24-1'
  AND g.grade_date = DATE '2026-11-20'
  AND st.email <> 'belov.k@student.edu';