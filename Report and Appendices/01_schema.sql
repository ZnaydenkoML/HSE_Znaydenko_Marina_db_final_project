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

