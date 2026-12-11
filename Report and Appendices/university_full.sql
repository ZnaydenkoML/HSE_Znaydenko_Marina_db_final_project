--=============================== ЧАСТЬ 1. СТРУКТУРА БАЗЫ ДАННЫХ ===============================

DROP TABLE IF EXISTS grades_archive     CASCADE;
DROP TABLE IF EXISTS grades             CASCADE;
DROP TABLE IF EXISTS enrollments        CASCADE;
DROP TABLE IF EXISTS courses            CASCADE;
DROP TABLE IF EXISTS semesters          CASCADE;
DROP TABLE IF EXISTS students           CASCADE;
DROP TABLE IF EXISTS student_groups     CASCADE;
DROP TABLE IF EXISTS teachers           CASCADE;
DROP TABLE IF EXISTS subjects           CASCADE;
DROP TABLE IF EXISTS subject_categories CASCADE;
DROP FUNCTION IF EXISTS check_grade_teacher() CASCADE;

-- 1. Создание таблицы "subject_categorie" (справочник, вынесен отдельно по 3НФ)
CREATE TABLE subject_categories (
    category_id  SERIAL       PRIMARY KEY,
    name         VARCHAR(50)  NOT NULL UNIQUE,
    description  TEXT
);

-- 2. Создание таблицы "subjects"
CREATE TABLE subjects (
    subject_id   SERIAL       PRIMARY KEY,
	name         VARCHAR(100) NOT NULL UNIQUE,
	category_id  INT          NOT NULL
	             REFERENCES subject_categories(category_id) ON DELETE RESTRICT,
	credits      SMALLINT     NOT NULL DEFAULT 3 CHECK (credits BETWEEN 1 AND 10),
	is_active    BOOLEAN      NOT NULL DEFAULT TRUE
);

-- 3. Создание таблицы "teachers"
CREATE TABLE teachers (
    teacher_id      SERIAL       PRIMARY KEY,
    last_name       VARCHAR(50)  NOT NULL,
    first_name      VARCHAR(50)  NOT NULL,
    middle_name     VARCHAR(50),
    birth_date      DATE         NOT NULL
                    CHECK (birth_date > DATE '1930-01-01' AND birth_date < CURRENT_DATE),
    email           VARCHAR(100) NOT NULL UNIQUE
                    CHECK (email ~* '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$'),
    phone           VARCHAR(20)  UNIQUE CHECK (phone ~ '^\+7[0-9]{10}$'),
    academic_degree VARCHAR(50),
    hire_date       DATE         NOT NULL DEFAULT CURRENT_DATE,
	CONSTRAINT uq_teacher_person UNIQUE NULLS NOT DISTINCT
        (last_name, first_name, middle_name, birth_date)
);

-- 4. Создание таблицы «student_groups»
CREATE TABLE student_groups (
    group_id         SERIAL      PRIMARY KEY,
    group_code       VARCHAR(20) NOT NULL UNIQUE,
    enrollment_year  SMALLINT    NOT NULL CHECK (enrollment_year BETWEEN 2000 AND 2100)
);

-- 5. Создание таблицы «students»
CREATE TABLE students (
    student_id       SERIAL       PRIMARY KEY,
    last_name        VARCHAR(50)  NOT NULL,
    first_name       VARCHAR(50)  NOT NULL,
    middle_name      VARCHAR(50),
    birth_date       DATE         NOT NULL
                     CHECK (birth_date > DATE '1930-01-01' AND birth_date < CURRENT_DATE),
    email            VARCHAR(100) NOT NULL UNIQUE
                     CHECK (email ~* '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$'),
    phone            VARCHAR(20)  UNIQUE CHECK (phone ~ '^\+7[0-9]{10}$'),
    address          VARCHAR(200),
    group_id         INT          NOT NULL
                     REFERENCES student_groups(group_id) ON DELETE RESTRICT,
    enrollment_date  DATE         NOT NULL,
    CONSTRAINT uq_student_person UNIQUE NULLS NOT DISTINCT
        (last_name, first_name, middle_name, birth_date),
    CONSTRAINT chk_student_age CHECK (enrollment_date >= birth_date + INTERVAL '14 years')
);

-- 6. Создание таблицы «semesters»
CREATE TABLE semesters (
    semester_id    SERIAL   PRIMARY KEY,
    academic_year  SMALLINT NOT NULL CHECK (academic_year BETWEEN 2000 AND 2100),
    term           SMALLINT NOT NULL CHECK (term IN (1, 2)),
    start_date     DATE     NOT NULL,
    end_date       DATE     NOT NULL,
    CONSTRAINT uq_semester UNIQUE (academic_year, term),
    CONSTRAINT chk_semester_dates CHECK (end_date > start_date)
);

-- 7. Создание таблицы «courses»
CREATE TABLE courses (
    course_id    SERIAL PRIMARY KEY,
    subject_id   INT NOT NULL REFERENCES subjects(subject_id)     ON DELETE RESTRICT,
    teacher_id   INT NOT NULL REFERENCES teachers(teacher_id)     ON DELETE RESTRICT,
    group_id     INT NOT NULL REFERENCES student_groups(group_id) ON DELETE RESTRICT,
    semester_id  INT NOT NULL REFERENCES semesters(semester_id)   ON DELETE RESTRICT,
    CONSTRAINT uq_course UNIQUE (subject_id, group_id, semester_id)
);

-- 8. Создание таблицы «enrollments»
CREATE TABLE enrollments (
    enrollment_id  SERIAL PRIMARY KEY,
    student_id     INT  NOT NULL REFERENCES students(student_id) ON DELETE CASCADE,
    course_id      INT  NOT NULL REFERENCES courses(course_id)   ON DELETE CASCADE,
    enrolled_at    DATE NOT NULL DEFAULT CURRENT_DATE,
    CONSTRAINT uq_enrollment UNIQUE (student_id, course_id)
);

-- 9. Создание таблицы «grades»
CREATE TABLE grades (
    grade_id       SERIAL      PRIMARY KEY,
    enrollment_id  INT         NOT NULL REFERENCES enrollments(enrollment_id) ON DELETE CASCADE,
    teacher_id     INT         NOT NULL REFERENCES teachers(teacher_id)       ON DELETE RESTRICT,
    grade_value    SMALLINT    NOT NULL CHECK (grade_value BETWEEN 1 AND 5),
    grade_type     VARCHAR(10) NOT NULL DEFAULT 'current'
                   CHECK (grade_type IN ('exam', 'test', 'current')),
    grade_date     DATE        NOT NULL DEFAULT CURRENT_DATE CHECK (grade_date <= CURRENT_DATE),
    comment        TEXT
);
 
CREATE UNIQUE INDEX uq_one_exam_per_enrollment
    ON grades (enrollment_id) WHERE grade_type = 'exam';

-- 10. Создание таблицы «grades_archive»
CREATE TABLE grades_archive (
    archive_id     SERIAL       PRIMARY KEY,
    subject_name   VARCHAR(100) NOT NULL,
    student_id     INT,
    student_name   VARCHAR(160) NOT NULL,
    teacher_name   VARCHAR(160) NOT NULL,
    group_code     VARCHAR(20),
    academic_year  SMALLINT,
    term           SMALLINT,
    grade_value    SMALLINT     NOT NULL,
    grade_type     VARCHAR(10)  NOT NULL,
    grade_date     DATE         NOT NULL,
    archived_at    TIMESTAMP    NOT NULL DEFAULT now()
);

-- 11. Создание триггера проверки преподавателя
CREATE FUNCTION check_grade_teacher() RETURNS trigger AS $$
DECLARE
    v_course_teacher INT;
BEGIN
    SELECT c.teacher_id INTO v_course_teacher
    FROM enrollments e JOIN courses c ON c.course_id = e.course_id
    WHERE e.enrollment_id = NEW.enrollment_id;
 
    IF v_course_teacher <> NEW.teacher_id THEN
        RAISE EXCEPTION 'Преподаватель % не ведёт курс для записи % (ведёт преподаватель %)',
            NEW.teacher_id, NEW.enrollment_id, v_course_teacher;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;
 
CREATE TRIGGER trg_check_grade_teacher
    BEFORE INSERT OR UPDATE ON grades
    FOR EACH ROW EXECUTE FUNCTION check_grade_teacher();

-- 12. Создание индексов
CREATE INDEX idx_subjects_category  ON subjects(category_id);
CREATE INDEX idx_students_group     ON students(group_id);
CREATE INDEX idx_courses_teacher    ON courses(teacher_id);
CREATE INDEX idx_courses_group      ON courses(group_id);
CREATE INDEX idx_courses_semester   ON courses(semester_id);
CREATE INDEX idx_enrollments_course ON enrollments(course_id);
CREATE INDEX idx_grades_enrollment  ON grades(enrollment_id);
CREATE INDEX idx_grades_teacher     ON grades(teacher_id);
CREATE INDEX idx_grades_date        ON grades(grade_date);



--=============================== ЧАСТЬ 2. ТЕСТОВЫЕ ДАННЫЕ ===============================

-- =====================================================================
-- Файл 02_seed.sql — тестовые данные
-- Запускать после 01_schema.sql: psql -d university -f 02_seed.sql
-- Все персональные данные вымышленные.
-- Данные подобраны так, чтобы каждый из 14 запросов (03_queries.sql)
-- возвращал непустой и показательный результат.
-- Текущий семестр в данных — осенний 2026/2027 (01.09.2026–31.01.2027).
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
 ('Начертательная геометрия',  5, 3);   -- больше не преподаётся (удаляется в запросе 13)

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
--    sem_no — номер семестра обучения группы (1, 2, 3 ...).
--    Номер вычисляется как (учебный год − год набора) × 2 + term.
--    Для одного предмета в разных группах могут быть разные
--    преподаватели (Матанализ в ИТ-24-2 ведёт Морозова) — это нужно
--    для сравнения групп и методик в запросе 10.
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
       -- в группе ИТ-24-2 матанализ ведёт другой преподаватель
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
  -- начертательная геометрия читалась только набору 2024 года, затем её исключили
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
--    Прошедшие семестры: 2 текущие оценки + 1 экзамен.
--    Текущий семестр: 3 текущие оценки (экзамены ещё не сданы).
--    Значение оценки вычисляется детерминированной формулой, поэтому
--    данные одинаковы при каждом запуске. Учитываются «способности»
--    студента и то, что группа ИТ-24-1 в среднем сильнее (для запроса 10).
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
    -- k = 0,1 — текущие оценки; k = 2 — экзамен (для прошедших) или третья текущая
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
             -- «способности» студента: у части студентов оценки выше/ниже
             + CASE student_id % 4 WHEN 0 THEN 1 WHEN 3 THEN -1 ELSE 0 END
             -- группа ИТ-24-1 в среднем сильнее
             + CASE WHEN group_code = 'ИТ-24-1' AND v BETWEEN 1 AND 3 THEN 1 ELSE 0 END)),
       CASE WHEN is_past AND k = 2 THEN 'exam' ELSE 'current' END,
       CASE
         WHEN is_past AND k = 2 THEN end_date - 10                 -- сессия
         WHEN is_past           THEN start_date + 30 + k * 40
         ELSE DATE '2026-09-25' + k * 28                           -- 25.09, 23.10, 20.11.2026
       END
FROM calc;

-- ---------------------------------------------------------------------
-- 10. Специальные сценарии для показательных результатов запросов
-- ---------------------------------------------------------------------
-- 10.1. Орлова М. (ИТ-24-1) и Ковалёв А. (ИТ-25-1) — круглые отличники:
--       все оценки «5» (запрос 8).
UPDATE grades SET grade_value = 5
WHERE enrollment_id IN (
    SELECT e.enrollment_id FROM enrollments e
    JOIN students st ON st.student_id = e.student_id
    WHERE st.email IN ('orlova.m@student.edu', 'kovalev.a@student.edu'));

-- 10.2. Белов К. (ЭК-24-1): сильный в математике (все «5»),
--       слабый в гуманитарных (все «2») — запрос 6.
UPDATE grades g SET grade_value = CASE sc.name WHEN 'Математические' THEN 5 ELSE 2 END
FROM enrollments e
JOIN students st           ON st.student_id = e.student_id
JOIN courses c             ON c.course_id   = e.course_id
JOIN subjects sb           ON sb.subject_id = c.subject_id
JOIN subject_categories sc ON sc.category_id = sb.category_id
WHERE g.enrollment_id = e.enrollment_id
  AND st.email = 'belov.k@student.edu'
  AND sc.name IN ('Математические', 'Гуманитарные');

-- 10.3. Текущий семестр: по «Методам оптимизации» серия двоек
--       за контрольную 20.11.2026 у группы ЭК-24-1 (запрос 7).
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

-- Быстрая проверка объёма данных:
-- SELECT 'students', count(*) FROM students UNION ALL
-- SELECT 'courses', count(*) FROM courses UNION ALL
-- SELECT 'enrollments', count(*) FROM enrollments UNION ALL
-- SELECT 'grades', count(*) FROM grades;



--=============================== ЧАСТЬ 3. ЗАПРОСЫ К БАЗЕ ДАННЫХ ===============================

-- =====================================================================
-- ЗАПРОС 1. Список студентов по определенному предмету
-- Логика: студент → запись на курс → курс → предмет
-- Показываем группу, семестр и преподавателя, у которого студент учился
-- =====================================================================
SELECT st.student_id,
       st.last_name || ' ' || st.first_name || ' ' || COALESCE(st.middle_name, '') AS student,
       sb.name AS subject,
       g.group_code,
       sem.academic_year || '/' || (sem.academic_year + 1) || ', семестр ' || sem.term AS semester,
       t.last_name || ' ' || t.first_name || ' ' || COALESCE(t.middle_name, '') AS teacher
FROM students st
JOIN enrollments    e   ON e.student_id   = st.student_id
JOIN courses        c   ON c.course_id    = e.course_id
JOIN subjects       sb  ON sb.subject_id  = c.subject_id
JOIN student_groups g   ON g.group_id     = c.group_id
JOIN semesters      sem ON sem.semester_id = c.semester_id
JOIN teachers       t   ON t.teacher_id   = c.teacher_id
WHERE sb.name = 'Математический анализ'          -- ПАРАМЕТР: название предмета
ORDER BY g.group_code, student;


-- =====================================================================
-- ЗАПРОС 2. Список предметов, которые преподает конкретный преподаватель
-- Логика: преподаватель → курсы → предметы. DISTINCT убирает повторы,
-- если предмет читается нескольким группам или в нескольких семестрах
-- =====================================================================
SELECT t.teacher_id,
       t.last_name || ' ' || t.first_name || ' ' || COALESCE(t.middle_name, '') AS teacher,
       sb.subject_id,
       sb.name                          AS subject,
       sc.name                          AS category,
       COUNT(DISTINCT c.group_id)       AS groups_count,
       STRING_AGG(DISTINCT g.group_code, ', ' ORDER BY g.group_code) AS groups
FROM teachers t
JOIN courses            c  ON c.teacher_id  = t.teacher_id
JOIN subjects           sb ON sb.subject_id = c.subject_id
JOIN subject_categories sc ON sc.category_id = sb.category_id
JOIN student_groups     g  ON g.group_id    = c.group_id
WHERE t.last_name = 'Петров' AND t.first_name = 'Алексей' AND t.middle_name = 'Иванович'   -- ПАРАМЕТР: ФИО (или t.teacher_id = 1)
GROUP BY t.teacher_id, sb.subject_id, sb.name, sc.name
ORDER BY t.teacher_id, sb.name;


-- =====================================================================
-- ЗАПРОС 3. Средний балл студента по всем предметам
-- Вариант А - для одного студента; вариант Б - для всех студентов
-- Учитываются все оценки (текущие, зачеты, экзамены)
-- =====================================================================
-- 3А. Один студент
SELECT st.student_id,
       st.last_name || ' ' || st.first_name || ' ' || COALESCE(st.middle_name, '') AS student,
       COUNT(gr.grade_id)                   AS grades_count,
       ROUND(AVG(gr.grade_value), 2)        AS avg_grade
FROM students st
JOIN enrollments e ON e.student_id    = st.student_id
JOIN grades     gr ON gr.enrollment_id = e.enrollment_id
WHERE st.student_id = 2                          -- ПАРАМЕТР: id студента
GROUP BY st.student_id, student;

-- 3Б. Все студенты, по убыванию среднего балла
SELECT st.student_id,
       st.last_name || ' ' || st.first_name || ' ' || COALESCE(st.middle_name, '') AS student,
       g.group_code,
       ROUND(AVG(gr.grade_value), 2)        AS avg_grade
FROM students st
JOIN student_groups g ON g.group_id     = st.group_id
JOIN enrollments    e ON e.student_id   = st.student_id
JOIN grades        gr ON gr.enrollment_id = e.enrollment_id
GROUP BY st.student_id, student, g.group_code
ORDER BY avg_grade DESC, student;


-- =====================================================================
-- ЗАПРОС 4. Рейтинг преподавателей по средней оценке студентов
-- RANK() присваивает место; при равенстве среднего места совпадают
-- =====================================================================
SELECT RANK() OVER (ORDER BY AVG(gr.grade_value) DESC) AS place,
       t.teacher_id,
       t.last_name || ' ' || t.first_name || ' ' || COALESCE(t.middle_name, '') AS teacher,
       COUNT(gr.grade_id)                AS grades_given,
       ROUND(AVG(gr.grade_value), 2)     AS avg_grade
FROM teachers t
JOIN grades gr ON gr.teacher_id = t.teacher_id
GROUP BY t.teacher_id, teacher
ORDER BY place;


-- =====================================================================
-- ЗАПРОС 5. Преподаватели, которые преподавали более 3 предметов
--           за последний год
-- «За последний год» = курсы в семестрах, которые пересекаются
-- с периодом [дата, на которую выполняется запрос (10.12.2026) − 1 год; 
-- дата, на которую выполняется запрос (10.12.2026)], дата, на которую
-- выполняется запрос (10.12.2026)
-- Считаем РАЗНЫЕ предметы (COUNT DISTINCT), а не курсы.
-- =====================================================================
SELECT t.teacher_id,
       t.last_name || ' ' || t.first_name || ' ' || COALESCE(t.middle_name, '') AS teacher,
       COUNT(DISTINCT c.subject_id)                              AS subjects_count,
       STRING_AGG(DISTINCT sb.name, ', ' ORDER BY sb.name)       AS subjects
FROM teachers t
JOIN courses   c   ON c.teacher_id   = t.teacher_id
JOIN subjects  sb  ON sb.subject_id  = c.subject_id
JOIN semesters sem ON sem.semester_id = c.semester_id
WHERE sem.end_date   >= DATE '2026-12-10' - INTERVAL '1 year'   -- дата, на которую выполняется запрос
  AND sem.start_date <= DATE '2026-12-10'
GROUP BY t.teacher_id, teacher
HAVING COUNT(DISTINCT c.subject_id) > 3
ORDER BY subjects_count DESC;


-- =====================================================================
-- ЗАПРОС 6. Студенты со средним баллом выше 4 по математическим
--           предметам, но ниже 3 по гуманитарным
-- AVG(...) FILTER (WHERE ...) считает среднее только по нужной категории
-- в рамках одной группировки
-- =====================================================================
SELECT st.student_id,
       st.last_name || ' ' || st.first_name || ' ' || COALESCE(st.middle_name, '') AS student,
       g.group_code,
       ROUND(AVG(gr.grade_value) FILTER (WHERE sc.name = 'Математические'), 2) AS avg_math,
       ROUND(AVG(gr.grade_value) FILTER (WHERE sc.name = 'Гуманитарные'),   2) AS avg_humanities
FROM students st
JOIN student_groups     g  ON g.group_id     = st.group_id
JOIN enrollments        e  ON e.student_id   = st.student_id
JOIN grades             gr ON gr.enrollment_id = e.enrollment_id
JOIN courses            c  ON c.course_id    = e.course_id
JOIN subjects           sb ON sb.subject_id  = c.subject_id
JOIN subject_categories sc ON sc.category_id = sb.category_id
GROUP BY st.student_id, student, g.group_code
HAVING AVG(gr.grade_value) FILTER (WHERE sc.name = 'Математические') > 4
   AND AVG(gr.grade_value) FILTER (WHERE sc.name = 'Гуманитарные')   < 3;

   
-- =====================================================================
-- ЗАПРОС 7. Предметы, по которым больше всего двоек в текущем семестре
-- Текущий семестр — семестр, в который попадает дата, в которую выполняется
-- запрос (10.12.2026)
-- Выводятся предметы с максимальным числом двоек (при равенстве — все)
-- Чтобы увидеть полный рейтинг, необходимо убрать условие WHERE place = 1
-- =====================================================================
-- 7А. Один предмет, по которому больше всего двоек
WITH current_semester AS (
    SELECT semester_id FROM semesters
    WHERE DATE '2026-12-10' BETWEEN start_date AND end_date    -- дата, на которую выполняется запрос
),
twos AS (
    SELECT sb.name                      AS subject,
           COUNT(*)                     AS twos_count,
           RANK() OVER (ORDER BY COUNT(*) DESC) AS place
    FROM grades gr
    JOIN enrollments e ON e.enrollment_id = gr.enrollment_id
    JOIN courses     c ON c.course_id     = e.course_id
    JOIN subjects   sb ON sb.subject_id   = c.subject_id
    WHERE c.semester_id IN (SELECT semester_id FROM current_semester)
      AND gr.grade_value = 2
    GROUP BY sb.name
)
SELECT place, subject, twos_count
FROM twos
WHERE place = 1
ORDER BY subject;


-- 7Б. Полный рейтинг предметов по числу двоек
WITH current_semester AS (
    SELECT semester_id FROM semesters
    WHERE DATE '2026-12-10' BETWEEN start_date AND end_date    -- дата отчета
),
twos AS (
    SELECT sb.name                      AS subject,
           COUNT(*)                     AS twos_count,
           RANK() OVER (ORDER BY COUNT(*) DESC) AS place
    FROM grades gr
    JOIN enrollments e ON e.enrollment_id = gr.enrollment_id
    JOIN courses     c ON c.course_id     = e.course_id
    JOIN subjects   sb ON sb.subject_id   = c.subject_id
    WHERE c.semester_id IN (SELECT semester_id FROM current_semester)
      AND gr.grade_value = 2
    GROUP BY sb.name
)
SELECT place, subject, twos_count
FROM twos
ORDER BY place, subject;


-- =====================================================================
-- ЗАПРОС 8. Студенты, получившие высший балл (5) по всем своим
--           экзаменам, и преподаватели, которые вели эти предметы
-- Шаг 1 (CTE): студенты, у которых минимальная экзаменационная оценка = 5
-- Шаг 2: выводим их экзамены с предметом и преподавателем
-- =====================================================================
WITH excellent AS (
    SELECT e.student_id
    FROM enrollments e
    JOIN grades gr ON gr.enrollment_id = e.enrollment_id
    WHERE gr.grade_type = 'exam'
    GROUP BY e.student_id
    HAVING MIN(gr.grade_value) = 5            -- все экзамены сданы на «5»
)
SELECT st.last_name || ' ' || st.first_name || ' ' || COALESCE(st.middle_name, '') AS student,
       g.group_code,
       sb.name                              AS subject,
       t.last_name || ' ' || t.first_name || ' ' || COALESCE(t.middle_name, '') AS teacher,
       gr.grade_date                        AS exam_date,
       gr.grade_value
FROM excellent ex
JOIN students       st ON st.student_id   = ex.student_id
JOIN student_groups g  ON g.group_id      = st.group_id
JOIN enrollments    e  ON e.student_id    = st.student_id
JOIN grades         gr ON gr.enrollment_id = e.enrollment_id AND gr.grade_type = 'exam'
JOIN courses        c  ON c.course_id     = e.course_id
JOIN subjects       sb ON sb.subject_id   = c.subject_id
JOIN teachers       t  ON t.teacher_id    = c.teacher_id
ORDER BY student, exam_date;

-- =====================================================================
-- ЗАПРОС 9. Изменение среднего балла студента по годам обучения
-- Год (курс) обучения = учебный год семестра − год поступления + 1
-- LAG() берет средний балл предыдущего года, разница показывает динамику
-- =====================================================================
-- 9А. Один студент
WITH yearly AS (
    SELECT st.student_id,
           st.last_name || ' ' || st.first_name || ' ' || COALESCE(st.middle_name, '') AS student,
           sem.academic_year - EXTRACT(YEAR FROM st.enrollment_date)::INT + 1 AS study_year,
           sem.academic_year || '/' || (sem.academic_year + 1)             AS academic_year,
           ROUND(AVG(gr.grade_value), 2)                                   AS avg_grade
    FROM students st
    JOIN enrollments e   ON e.student_id    = st.student_id
    JOIN grades     gr   ON gr.enrollment_id = e.enrollment_id
    JOIN courses     c   ON c.course_id     = e.course_id
    JOIN semesters  sem  ON sem.semester_id = c.semester_id
    WHERE st.student_id = 2                       -- ПАРАМЕТР: id студента (все студенты — в варианте 9Б)
    GROUP BY st.student_id, student, study_year, sem.academic_year
)
SELECT student,
       study_year,
       academic_year,
       avg_grade,
       avg_grade - LAG(avg_grade) OVER (PARTITION BY student_id ORDER BY study_year) AS change_vs_prev_year
FROM yearly
ORDER BY student, study_year;

-- 9Б. Все студенты
WITH yearly AS (
    SELECT st.student_id,
           st.last_name || ' ' || st.first_name || ' ' || COALESCE(st.middle_name, '') AS student,
           sem.academic_year - EXTRACT(YEAR FROM st.enrollment_date)::INT + 1 AS study_year,
           sem.academic_year || '/' || (sem.academic_year + 1)             AS academic_year,
           ROUND(AVG(gr.grade_value), 2)                                   AS avg_grade
    FROM students st
    JOIN enrollments e   ON e.student_id    = st.student_id
    JOIN grades     gr   ON gr.enrollment_id = e.enrollment_id
    JOIN courses     c   ON c.course_id     = e.course_id
    JOIN semesters  sem  ON sem.semester_id = c.semester_id
    GROUP BY st.student_id, student, study_year, sem.academic_year
)
SELECT student,
       study_year,
       academic_year,
       avg_grade,
       avg_grade - LAG(avg_grade) OVER (PARTITION BY student_id ORDER BY study_year) AS change_vs_prev_year
FROM yearly
ORDER BY student, study_year;



-- =====================================================================
-- ЗАПРОС 10. Группы, в которых средний балл выше, чем в других,
--            по аналогичным предметам
-- Сравниваем группы только по тем предметам, которые изучали
-- не менее двух групп. Для каждой пары «предмет — группа» считаем
-- средний балл группы и средний балл ОСТАЛЬНЫХ групп по тому же
-- предмету; положительная разница — группа лучше остальных
-- В выдаче виден и преподаватель — это помогает отделить влияние
-- методики (разные преподаватели) от состава группы (один преподаватель)
-- =====================================================================
-- 10А. Детализация по предметам
WITH group_subject AS (
    SELECT sb.name                     AS subject,
           g.group_code,
           STRING_AGG(DISTINCT t.last_name || ' ' || t.first_name || ' ' || COALESCE(t.middle_name, ''), ', ') AS teachers,
           SUM(gr.grade_value)         AS sum_grade,
           COUNT(*)                    AS cnt
    FROM grades gr
    JOIN enrollments    e  ON e.enrollment_id = gr.enrollment_id
    JOIN courses        c  ON c.course_id     = e.course_id
    JOIN subjects       sb ON sb.subject_id   = c.subject_id
    JOIN student_groups g  ON g.group_id      = c.group_id
    JOIN teachers       t  ON t.teacher_id    = c.teacher_id
    GROUP BY sb.name, g.group_code
),
compared AS (
    SELECT subject, group_code, teachers,
           ROUND(sum_grade::NUMERIC / cnt, 2) AS group_avg,
           ROUND((SUM(sum_grade) OVER w - sum_grade)::NUMERIC
                 / NULLIF(SUM(cnt) OVER w - cnt, 0), 2) AS others_avg,
           COUNT(*) OVER w                              AS groups_on_subject,
           RANK() OVER (PARTITION BY subject ORDER BY sum_grade::NUMERIC / cnt DESC) AS place
    FROM group_subject
    WINDOW w AS (PARTITION BY subject)
)
SELECT subject, group_code, teachers, group_avg, others_avg,
       group_avg - others_avg AS difference, place
FROM compared
WHERE groups_on_subject >= 2
ORDER BY subject, place;

-- 10Б. Итог: у каких групп чаще всего лучший результат по предметам
WITH group_subject AS (
    SELECT c.subject_id, c.group_id, AVG(gr.grade_value) AS group_avg
    FROM grades gr
    JOIN enrollments e ON e.enrollment_id = gr.enrollment_id
    JOIN courses     c ON c.course_id     = e.course_id
    GROUP BY c.subject_id, c.group_id
),
ranked AS (
    SELECT *,
           RANK()   OVER (PARTITION BY subject_id ORDER BY group_avg DESC) AS place,
           AVG(group_avg) OVER (PARTITION BY subject_id)                   AS subject_avg,
           COUNT(*) OVER (PARTITION BY subject_id)                         AS groups_on_subject
    FROM group_subject
)
SELECT g.group_code,
       COUNT(*)                                        AS compared_subjects,
       COUNT(*) FILTER (WHERE place = 1)               AS first_places,
       ROUND(AVG(group_avg - subject_avg), 2)          AS avg_advantage
FROM ranked r
JOIN student_groups g ON g.group_id = r.group_id
WHERE groups_on_subject >= 2
GROUP BY g.group_code
ORDER BY first_places DESC, avg_advantage DESC;


-- =====================================================================
-- ЗАПРОС 11. Вставка записи о новом студенте с личной информацией
-- Группа ищется по коду, а не по id. RETURNING возвращает присвоенный id
-- Второй запрос сразу записывает студента на курсы текущего семестра
-- его группы. Транзакция: либо выполняются оба шага, либо ни один
-- =====================================================================

-- До вставки записи о новом студенте зафиксируем, сколько студентов в базе
-- до вставки

SELECT (SELECT COUNT(*) FROM students)    AS students_total,
       (SELECT COUNT(*) FROM enrollments) AS enrollments_total,
       (SELECT COUNT(*) FROM students
         WHERE email = 'alekseev.n@student.edu') AS alekseev_exists;

-- Вставка записи о новом студенте с личной информацией

BEGIN;

INSERT INTO students (last_name, first_name, middle_name, birth_date,
                      email, phone, address, group_id, enrollment_date)
VALUES ('Алексеев', 'Никита', 'Романович', '2007-07-19',
        'alekseev.n@student.edu', '+79250000025', 'Москва, ул. Студенческая, 33',
        (SELECT group_id FROM student_groups WHERE group_code = 'ИТ-25-1'),
        '2025-09-01')
RETURNING student_id, last_name, first_name, email;

INSERT INTO enrollments (student_id, course_id)
SELECT st.student_id, c.course_id
FROM students st
JOIN courses   c   ON c.group_id = st.group_id
JOIN semesters sem ON sem.semester_id = c.semester_id
WHERE st.email = 'alekseev.n@student.edu'
  AND DATE '2026-12-10' BETWEEN sem.start_date AND sem.end_date;   -- дата отчёта

COMMIT;

-- Проверка, что количество студентов и записей на курсы изменилось
SELECT (SELECT COUNT(*) FROM students)    AS students_total,
       (SELECT COUNT(*) FROM enrollments) AS enrollments_total,
       (SELECT COUNT(*) FROM students
         WHERE email = 'alekseev.n@student.edu') AS alekseev_exists;

-- Вывод списка курсов, на которые записан новый студент
SELECT st.last_name || ' ' || st.first_name || ' ' || COALESCE(st.middle_name, '') AS student,
       sb.name AS subject,
       sem.academic_year || '/' || (sem.academic_year + 1) || ', семестр ' || sem.term AS semester,
       t.last_name || ' ' || t.first_name || ' ' || COALESCE(t.middle_name, '') AS teacher
FROM students st
JOIN enrollments e ON e.student_id  = st.student_id
JOIN courses     c ON c.course_id   = e.course_id
JOIN subjects   sb ON sb.subject_id = c.subject_id
JOIN semesters sem ON sem.semester_id = c.semester_id
JOIN teachers    t ON t.teacher_id  = c.teacher_id
WHERE st.email = 'alekseev.n@student.edu'
ORDER BY sb.name;

-- Проверка, что запись о новом студенте появилась в базе данных
SELECT st.student_id,
       st.last_name || ' ' || st.first_name || ' ' || COALESCE(st.middle_name, '') AS student,
       st.birth_date, st.email, st.phone, st.address, g.group_code, st.enrollment_date
FROM students st
JOIN student_groups g ON g.group_id = st.group_id
WHERE st.email = 'alekseev.n@student.edu';


-- =====================================================================
-- ЗАПРОС 12. Обновление контактной информации преподавателя
-- 12А — по идентификационному номеру; 12Б — по ФИО
-- Ограничения CHECK/UNIQUE не дадут записать некорректный или
-- чужой email/телефон
-- =====================================================================

-- До обновления данных зафиксируем контакты преподавателей 
SELECT teacher_id,
       last_name || ' ' || first_name || ' ' || COALESCE(middle_name, '') AS teacher,
       email, phone
FROM teachers
WHERE teacher_id = 1
   OR (last_name = 'Волкова' AND first_name = 'Елена' AND middle_name = 'Петровна')
ORDER BY teacher_id;

-- 12А. Обновление информации по teacher_id
UPDATE teachers
SET email = 'a.petrov@univ.edu',
    phone = '+79169990001'
WHERE teacher_id = 1                              -- ПАРАМЕТР: id преподавателя
RETURNING teacher_id, last_name, first_name, middle_name, email, phone;

-- 12Б. По ФИО. Если найдено несколько тезок, обновление не выполняется
--      (условие с подзапросом COUNT = 1 защищает от массового изменения)
UPDATE teachers
SET email = 'e.volkova@univ.edu',
    phone = '+79169990002'
WHERE last_name = 'Волкова' AND first_name = 'Елена' AND middle_name = 'Петровна'
  AND (SELECT COUNT(*) FROM teachers
       WHERE last_name = 'Волкова' AND first_name = 'Елена' AND middle_name = 'Петровна') = 1
RETURNING teacher_id, last_name, first_name, middle_name, email, phone;

-- Проверка, что контактные данные преподавателей обновились
SELECT teacher_id,
       last_name || ' ' || first_name || ' ' || COALESCE(middle_name, '') AS teacher,
       email, phone
FROM teachers
WHERE teacher_id = 1
   OR (last_name = 'Волкова' AND first_name = 'Елена' AND middle_name = 'Петровна')
ORDER BY teacher_id;


-- =====================================================================
-- ЗАПРОС 13. Удаление предмета, который больше не преподают
-- Зависимости: предмет → курсы → записи студентов → оценки
-- Внешний ключ courses.subject_id имеет ON DELETE RESTRICT, поэтому
-- случайно удалить предмет с курсами нельзя — удаление выполняется
-- осознанно, в транзакции:
--   1) оценки по предмету копируются в архив grades_archive
--      (история успеваемости не теряется);
--   2) удаляются курсы — записи и оценки удаляются каскадно
--      (ON DELETE CASCADE в enrollments и grades);
--   3) удаляется сам предмет
-- =====================================================================

-- До удаления предмета, который больше не преподают, выполним запрос,
-- который покажет, что зависит от предмета

SELECT sb.subject_id, sb.name,
       (SELECT COUNT(*) FROM courses c WHERE c.subject_id = sb.subject_id) AS courses,
       (SELECT COUNT(*) FROM enrollments e JOIN courses c ON c.course_id = e.course_id
         WHERE c.subject_id = sb.subject_id) AS enrollments,
       (SELECT COUNT(*) FROM grades gr JOIN enrollments e ON e.enrollment_id = gr.enrollment_id
         JOIN courses c ON c.course_id = e.course_id
         WHERE c.subject_id = sb.subject_id) AS grades
FROM subjects sb
WHERE sb.name = 'Начертательная геометрия';

-- До удаления данных посмотрим, сколько строк сейчас в каждой таблице,
-- которой касается удаление предмета

SELECT (SELECT COUNT(*) FROM subjects)       AS subjects_total,
       (SELECT COUNT(*) FROM courses)        AS courses_total,
       (SELECT COUNT(*) FROM enrollments)    AS enrollments_total,
       (SELECT COUNT(*) FROM grades)         AS grades_total,
       (SELECT COUNT(*) FROM grades_archive) AS archive_total;

-- Удаление данных о предмете, который больше не преподают

BEGIN;

-- 1) Архивируем оценки
INSERT INTO grades_archive (subject_name, student_id, student_name, teacher_name,
                            group_code, academic_year, term,
                            grade_value, grade_type, grade_date)
SELECT sb.name,
       st.student_id,
       st.last_name || ' ' || st.first_name || ' ' || COALESCE(st.middle_name, ''),
       t.last_name  || ' ' || t.first_name  || ' ' || COALESCE(t.middle_name, ''),
       g.group_code, sem.academic_year, sem.term,
       gr.grade_value, gr.grade_type, gr.grade_date
FROM grades gr
JOIN enrollments    e   ON e.enrollment_id = gr.enrollment_id
JOIN students       st  ON st.student_id   = e.student_id
JOIN courses        c   ON c.course_id     = e.course_id
JOIN subjects       sb  ON sb.subject_id   = c.subject_id
JOIN teachers       t   ON t.teacher_id    = gr.teacher_id
JOIN student_groups g   ON g.group_id      = c.group_id
JOIN semesters      sem ON sem.semester_id = c.semester_id
WHERE sb.name = 'Начертательная геометрия';      -- ПАРАМЕТР: название предмета

-- 2) Удаляем курсы предмета (каскадно удаляются записи и оценки)
DELETE FROM courses
WHERE subject_id = (SELECT subject_id FROM subjects WHERE name = 'Начертательная геометрия');

-- 3) Удаляем предмет
DELETE FROM subjects
WHERE name = 'Начертательная геометрия'
RETURNING subject_id, name;

COMMIT;

-- После удаления предмета, который больше не преподают, выполним проверку
-- 1.
SELECT sb.subject_id, sb.name,
       (SELECT COUNT(*) FROM courses c WHERE c.subject_id = sb.subject_id) AS courses,
       (SELECT COUNT(*) FROM enrollments e JOIN courses c ON c.course_id = e.course_id
         WHERE c.subject_id = sb.subject_id) AS enrollments,
       (SELECT COUNT(*) FROM grades gr JOIN enrollments e ON e.enrollment_id = gr.enrollment_id
         JOIN courses c ON c.course_id = e.course_id
         WHERE c.subject_id = sb.subject_id) AS grades
FROM subjects sb
WHERE sb.name = 'Начертательная геометрия';

-- 2.
SELECT (SELECT COUNT(*) FROM subjects)       AS subjects_total,
       (SELECT COUNT(*) FROM courses)        AS courses_total,
       (SELECT COUNT(*) FROM enrollments)    AS enrollments_total,
       (SELECT COUNT(*) FROM grades)         AS grades_total,
       (SELECT COUNT(*) FROM grades_archive) AS archive_total;

-- Проверка: оценки сохранены в архиве
SELECT subject_name, COUNT(*) AS archived_grades
FROM grades_archive GROUP BY subject_name;

-- Посмотрим, что именно сохранено в архиве
SELECT * FROM grades_archive ORDER BY archive_id LIMIT 5;


-- =====================================================================
-- ЗАПРОС 14. Вставка новой оценки студенту по предмету
--            с указанием даты, преподавателя и оценки
-- Запись на курс находится по студенту, предмету и текущему семестру
-- Триггер trg_check_grade_teacher проверит, что оценку ставит
-- преподаватель этого курса; CHECK — что оценка от 1 до 5
-- =====================================================================

-- До выполнения основного запроса посчитаем все оценки в базе данных
SELECT COUNT(*) AS grades_total FROM grades;

-- Выведем оценки отдельного студента по предмету в текущем семестре
SELECT gr.grade_id, gr.enrollment_id,
       st.last_name || ' ' || st.first_name || ' ' || COALESCE(st.middle_name, '') AS student,
       sb.name AS subject,
       t.last_name || ' ' || t.first_name || ' ' || COALESCE(t.middle_name, '') AS teacher,
       gr.grade_value, gr.grade_type, gr.grade_date, gr.comment
FROM grades gr
JOIN enrollments e ON e.enrollment_id = gr.enrollment_id
JOIN students   st ON st.student_id   = e.student_id
JOIN courses     c ON c.course_id     = e.course_id
JOIN subjects   sb ON sb.subject_id   = c.subject_id
JOIN semesters sem ON sem.semester_id = c.semester_id
JOIN teachers    t ON t.teacher_id    = gr.teacher_id
WHERE st.email = 'ivanov.p@student.edu'
  AND sb.name  = 'Программирование'
  AND DATE '2026-11-27' BETWEEN sem.start_date AND sem.end_date
ORDER BY gr.grade_date, gr.grade_id;

-- Вставка новой оценки студенту по предмету с указанием даты, преподавателя и оценки
INSERT INTO grades (enrollment_id, teacher_id, grade_value, grade_type, grade_date, comment)
SELECT e.enrollment_id,
       t.teacher_id,
       4,                                         -- ПАРАМЕТР: оценка
       'test',                                    -- ПАРАМЕТР: тип (exam / test / current)
       DATE '2026-11-27',                         -- ПАРАМЕТР: дата
       'Зачёт по разделу «Нормализация»'
FROM students st
JOIN enrollments e   ON e.student_id   = st.student_id
JOIN courses     c   ON c.course_id    = e.course_id
JOIN subjects    sb  ON sb.subject_id  = c.subject_id
JOIN semesters   sem ON sem.semester_id = c.semester_id
JOIN teachers    t   ON t.teacher_id   = c.teacher_id
WHERE st.email = 'ivanov.p@student.edu'           -- ПАРАМЕТР: студент
  AND sb.name  = 'Программирование'               -- ПАРАМЕТР: предмет
  AND t.last_name = 'Смирнов'                     -- ПАРАМЕТР: преподаватель
  AND DATE '2026-11-27' BETWEEN sem.start_date AND sem.end_date
RETURNING grade_id, enrollment_id, teacher_id, grade_value, grade_type, grade_date;

-- После вставки новой оценки, выполним проверку
-- 1. Вновь посчитаем все оценки в базе данных
SELECT COUNT(*) AS grades_total FROM grades;

-- 2. Выведем оценки отдельного студента по предмету в текущем семестре
SELECT gr.grade_id, gr.enrollment_id,
       st.last_name || ' ' || st.first_name || ' ' || COALESCE(st.middle_name, '') AS student,
       sb.name AS subject,
       t.last_name || ' ' || t.first_name || ' ' || COALESCE(t.middle_name, '') AS teacher,
       gr.grade_value, gr.grade_type, gr.grade_date, gr.comment
FROM grades gr
JOIN enrollments e ON e.enrollment_id = gr.enrollment_id
JOIN students   st ON st.student_id   = e.student_id
JOIN courses     c ON c.course_id     = e.course_id
JOIN subjects   sb ON sb.subject_id   = c.subject_id
JOIN semesters sem ON sem.semester_id = c.semester_id
JOIN teachers    t ON t.teacher_id    = gr.teacher_id
WHERE st.email = 'ivanov.p@student.edu'
  AND sb.name  = 'Программирование'
  AND DATE '2026-11-27' BETWEEN sem.start_date AND sem.end_date
ORDER BY gr.grade_date, gr.grade_id;