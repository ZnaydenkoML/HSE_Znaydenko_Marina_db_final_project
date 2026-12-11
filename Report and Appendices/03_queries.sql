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
