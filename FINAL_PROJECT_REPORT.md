# Final Project Report: Online Examination and Result Processing System (OERPS)

**Institution:** Bahria University (Karachi Campus) — Department of Computer Science  
**Course Title:** Advance Databases Lab (`CSL-470`) | **Class:** BS (CS) – 7B  
**Course Instructor:** Miss Fasiha Ikram | **Senior Lab Instructor:** Muhammad Hanzala Shamsi  
**Live Deployment URL:** https://oerps-web-production.up.railway.app  

---

## Group Members & Module Distribution

| Group Member | Enrollment / Reg. No | Assigned Modules & Responsibilities |
| :--- | :--- | :--- |
| **Ayesha Ahmed Class 6** | `02-134232-037` | Student Management Module, Teacher Management Module, ERD Design, and 3NF Database Schema Design |
| **Basim Khurram Gul** | `02-134232-052` | Examination Management Module, Question Bank Module, Transaction Processing, and Concurrency Control |
| **Maryam Bano** | `02-134232-007` | Result Processing Module, Report Generation Module, Database Security (RBAC & RLS), Backup & Recovery, Documentation, and Testing |

---

## 1. Executive Summary & Problem Statement

Traditional paper-based examination and manual result preparation workflows suffer from human grading errors, data duplication across spreadsheets, delayed result announcements, weak access control, and concurrency bottlenecks when multiple students submit exams at the same time.

The **Online Examination and Result Processing System (OERPS)** is a database-driven full-stack web application built with **PostgreSQL** (`SQL` / `PL/pgSQL`), **Python (Flask + `psycopg 3`)**, and **HTML5 / CSS3 / Vanilla JavaScript**. Rather than abstracting SQL behind an ORM, every core operation—student enrollment, concurrency-safe attempt creation, live answer auto-saving, trigger-based objective grading, analytical reporting, and database administration—executes directly through normalized relational tables, explicit ACID transactions, stored procedures, triggers, views, B-Tree/GIN indexes, and PostgreSQL Row-Level Security (RLS).

---

## 2. System Architecture & Technology Stack

```mermaid
flowchart TD
    Browser["Web Browser (Admin, Teacher, Student Portals)"] --> Proxy["HTTPS Reverse Proxy (Railway / Cloudflare)"]
    Proxy --> WSGI["Production WSGI Server (Gunicorn / Waitress)"]
    WSGI --> Flask["Flask Blueprints + RBAC & CSRF Layer"]
    Flask --> Pool["Psycopg 3 Connection Pool & Explicit Transaction Manager"]
    Pool -->|"Writes & Transactional Reads"| PGPrimary[("PostgreSQL Primary Database")]
    Pool -.->|"Read-Only Reporting (Optional)"| PGReplica[("PostgreSQL Read Replica")]
    PGPrimary --> PL["PL/pgSQL Layer (Procedures, Functions, Triggers, Views)"]
    PGPrimary --> Sec["PostgreSQL Roles & Row-Level Security (RLS)"]
    Backup["pg_dump / pg_restore Utility"] <--> PGPrimary
```

| Layer | Technology Implemented | Purpose |
| :--- | :--- | :--- |
| **Database Engine** | PostgreSQL 16 (local) / PostgreSQL 18 (Railway cloud) | Relational storage, PL/pgSQL automation, concurrency control, RLS |
| **DB Connectivity** | `psycopg[binary] 3.2.3` + `psycopg_pool 3.2.4` | Parameterized SQL, explicit `BEGIN`/`COMMIT`/`ROLLBACK`, connection pooling |
| **Backend Framework** | Python 3.12 + Flask 3.1.0 | Modular Blueprints, PBKDF2-SHA256 auth, CSRF protection, `@role_required` |
| **WSGI Production** | Gunicorn 23.0.0 (Linux/Docker) / Waitress 3.0.2 (Windows) | Multi-worker/multi-threaded production HTTP serving |
| **Frontend** | HTML5, CSS3, Vanilla JavaScript | Responsive role portals, live exam countdown timer, AJAX auto-save, DBA console |
| **Cloud Deployment** | Docker + Railway (`oerps-csl470`) | 24/7 cloud hosting with managed PostgreSQL volume |

---

## 3. Database Design & Normalization (1NF, 2NF, 3NF)

### 3.1 Entity-Relationship Diagram (ERD)

```mermaid
erDiagram
    USERS ||--o| STUDENTS : "specializes"
    USERS ||--o| TEACHERS : "specializes"
    DEPARTMENTS ||--o{ STUDENTS : "contains"
    DEPARTMENTS ||--o{ TEACHERS : "employs"
    DEPARTMENTS ||--o{ COURSES : "offers"

    TEACHERS ||--o{ COURSE_ASSIGNMENTS : "assigned"
    COURSES ||--o{ COURSE_ASSIGNMENTS : "taught in"
    STUDENTS ||--o{ ENROLLMENTS : "enrolls"
    COURSES ||--o{ ENROLLMENTS : "has"

    COURSES ||--o{ QUESTION_CATEGORIES : "organizes"
    QUESTION_CATEGORIES ||--o{ QUESTIONS : "groups"
    TEACHERS ||--o{ QUESTIONS : "authors"
    QUESTIONS ||--|{ QUESTION_OPTIONS : "contains"

    COURSES ||--o{ EXAMS : "schedules"
    TEACHERS ||--o{ EXAMS : "creates"
    EXAMS ||--|{ EXAM_QUESTIONS : "selects"
    QUESTIONS ||--o{ EXAM_QUESTIONS : "appears in"

    STUDENTS ||--o{ EXAM_ATTEMPTS : "attempts"
    EXAMS ||--o{ EXAM_ATTEMPTS : "receives"
    EXAM_ATTEMPTS ||--o{ STUDENT_ANSWERS : "captures"
    QUESTIONS ||--o{ STUDENT_ANSWERS : "answered by"
    QUESTION_OPTIONS ||--o{ STUDENT_ANSWERS : "chosen in"

    EXAM_ATTEMPTS ||--|| RESULTS : "evaluates to"
    USERS ||--o{ AUDIT_LOGS : "recorded in"
    USERS ||--o{ BACKUP_LOGS : "initiates"
```

### 3.2 Normalization Justification
- **First Normal Form (1NF):** All attributes are atomic with no repeating groups. Multiple-choice and True/False options (`A`, `B`, `C`, `D`) are stored as separate rows in `question_options` rather than `opt1..opt4` columns or delimited strings.
- **Second Normal Form (2NF):** Every non-key attribute in junction tables (`course_assignments`, `enrollments`, `exam_questions`, `student_answers`) depends on the entire composite/surrogate key. Per-exam question point values (`marks`) and ordering (`question_order`) are placed in `exam_questions`, separate from reusable question definitions in `questions`.
- **Third Normal Form (3NF):** All transitive dependencies are eliminated:
  - `departments` separates department codes and names from `students`, `teachers`, and `courses`.
  - `users` stores shared authentication fields (`username`, `email`, `password_hash`, `role`, `is_active`), while `students` and `teachers` hold role-specific attributes.
  - `results` links strictly to `attempt_id` rather than duplicating `student_id`, `course_id`, or `exam_id`; reporting views reconstruct full summaries via indexed joins.

### 3.3 Relational Schema Summary (17 Tables)
Defined in `sql/01_schema.sql` with `PRIMARY KEY`, `FOREIGN KEY` (`ON DELETE CASCADE`/`RESTRICT`/`SET NULL`), `UNIQUE`, `NOT NULL`, and `CHECK` constraints:
1. `users` (`role IN ('ADMIN', 'TEACHER', 'STUDENT')`)
2. `departments` (`code`, `name`)
3. `students` (`registration_no`, `semester BETWEEN 1 AND 12`)
4. `teachers` (`employee_code`, `designation`)
5. `courses` (`course_code`, `credit_hours BETWEEN 1 AND 6`)
6. `course_assignments` (`UNIQUE(teacher_id, course_id, semester_term)`)
7. `enrollments` (`UNIQUE(student_id, course_id)`, `status IN ('ACTIVE','DROPPED','COMPLETED')`)
8. `question_categories` (`UNIQUE(course_id, name)`)
9. `questions` (`question_type IN ('MCQ','TRUE_FALSE')`, `difficulty IN ('EASY','MEDIUM','HARD')`, `default_marks > 0`)
10. `question_options` (`option_label IN ('A','B','C','D')`, `UNIQUE(question_id, option_label)`)
11. `exams` (`chk_exam_window: end_time > start_time`, `passing_marks <= total_marks`, optimistic `version`)
12. `exam_questions` (`UNIQUE(exam_id, question_id)`, `UNIQUE(exam_id, question_order)`)
13. `exam_attempts` (`UNIQUE(exam_id, student_id, attempt_number)`, `chk_attempt_expiry: expires_at > started_at`)
14. `student_answers` (`UNIQUE(attempt_id, question_id)`, configured `WITH (fillfactor = 85)`)
15. `results` (`attempt_id UNIQUE`, `percentage BETWEEN 0 AND 100`, `grade IN ('A','B+','B','C+','C','D','F')`)
16. `audit_logs` (`BIGSERIAL`, `JSONB` details payload)
17. `backup_logs` (`format IN ('CUSTOM','PLAIN_SQL')`, `status IN ('SUCCESS','FAILED','RESTORED')`)

---

## 4. Implementation of Advanced Database Concepts

All 12 advanced database concepts specified in the project proposal are implemented and demonstrable directly in SQL and through the **DBA Console (`/dba/console`)**:

| # | Concept | Implementation Details |
| :--- | :--- | :--- |
| 1 | **Database Modeling** | 17-table normalized ERD with strict referential integrity (`sql/01_schema.sql`). |
| 2 | **Normalization** | Verified 1NF, 2NF, and 3NF separation across users, profiles, departments, questions, options, attempts, and results. |
| 3 | **File Organization** | `student_answers` uses `WITH (fillfactor = 85)` to reserve 15% page space for PostgreSQL Heap-Only Tuple (HOT) updates during live answer auto-saving, plus physical `CLUSTER student_answers USING student_answers_attempt_id_question_id_key`. Heap/index sizes are monitored via `pg_relation_size` and `pg_indexes_size`. |
| 4 | **Indexing** | 51 total indexes across PKs, unique keys, B-Tree indexes (`idx_students_reg_no`, `idx_exams_course_status_window`, `idx_attempts_exam_student_status`, `idx_results_evaluated_at`), partial indexes (`idx_questions_course_cat_diff WHERE is_active = TRUE`, `idx_attempts_active_only WHERE status = 'IN_PROGRESS'`), and a `GIN` index (`idx_audit_logs_details_gin` on JSONB `details`) (`sql/02_indexes.sql`). |
| 5 | **Transaction Processing** | `app/db.py` disables autocommit and wraps every database operation in explicit `BEGIN` / `COMMIT` / `ROLLBACK` ACID blocks via `db_transaction()`. Multi-step operations (student registration, question + options creation) commit or roll back atomically. |
| 6 | **Concurrency Control** | `sp_start_exam_attempt` uses `pg_advisory_xact_lock(p_exam_id, p_student_id)` to serialize simultaneous starts for the same student/exam without deadlocks. `sp_submit_exam_attempt` uses pessimistic row locking (`SELECT ... FOR UPDATE`) for idempotent double-submit protection. `exams` uses an optimistic `version` column check on status updates. Analytical reports run under `REPEATABLE READ` isolation. |
| 7 | **Recovery Techniques** | `scripts/backup_restore.py` wraps `pg_dump` (custom `.dump` and plain `.sql`) and `pg_restore`/`psql`, logging every operation to `backup_logs`, with one-click Backup, Download, and Restore controls in `/dba/console`. PostgreSQL WAL crash recovery handles abrupt restarts automatically. |
| 8 | **Query Optimization** | Eliminated N+1 queries using `JSON_AGG` question/option aggregation and CTE-based summary views (`vw_course_result_summary`). `/dba/console` includes a live `EXPLAIN (ANALYZE, BUFFERS, FORMAT TEXT)` inspector on indexed queries. |
| 9 | **Database Programming** | **Functions:** `fn_calculate_grade`, `fn_check_exam_eligibility`, `fn_get_student_transcript`. **Stored Procedures:** `sp_enroll_student`, `sp_start_exam_attempt`, `sp_save_student_answer`, `sp_submit_exam_attempt`. **Triggers:** `trg_auto_evaluate_attempt`, `trg_prevent_answer_mutation_after_submit`, `trg_audit_results`, `trg_*_updated_at`. **Views:** `vw_student_exam_options`, `vw_student_results`, `vw_course_result_summary`, `vw_exam_analytics` (`sql/03_plpgsql.sql`, `sql/04_triggers_views.sql`). |
| 10 | **Integrity & Security** | Application layer: salted PBKDF2-SHA256 (120,000 iterations) password hashing, HTTP-only session cookies, CSRF tokens, `@role_required`. Database layer: least-privilege roles (`oerps_admin`, `oerps_teacher`, `oerps_student`), `SECURITY DEFINER` controlled procedures/triggers, answer-key isolation via `vw_student_exam_options`, and **Row-Level Security (RLS)** on `exam_attempts`, `student_answers`, and `results` (`sql/05_security_rls.sql`). |
| 11 | **Database Administration** | `/dba/console` displays live `pg_stat_activity`, `pg_stat_user_tables` live/dead tuples, storage sizes, index scan counts (`pg_stat_user_indexes`), and backup/restore history. |
| 12 | **Distributed DB Concepts** | `sql/07_replication_setup.sql` and `docker-compose.yml` provide a Primary + Read-Replica PostgreSQL logical replication topology (`PUBLICATION`/`SUBSCRIPTION`), and `app/db.py` supports automatic `READ_REPLICA_URL` routing for `read_only=True` analytical reporting queries. |

---

## 5. Application Modules Implemented

1. **Admin Module (`app/blueprints/admin.py`):** Overview dashboard with KPI cards, course summaries, and recent audit logs; full CRUD & search for students, teachers, departments, courses, teacher course assignments, and student enrollments via `sp_enroll_student`.
2. **Student Module (`app/blueprints/auth.py`, `exams.py`):** Self-registration, login, profile updates, enrolled course listing, and eligibility-checked exam dashboard via `fn_check_exam_eligibility`.
3. **Teacher Module (`app/blueprints/teacher.py`):** Assigned course overview, active question counts, exam analytics, and recent auto-graded submissions.
4. **Question Bank Module (`app/blueprints/question_bank.py`):** Course-scoped categories and atomic MCQ / True-False creation, filtering by course/difficulty/text, and safe archiving when referenced by existing exams.
5. **Examination Module (`app/blueprints/exams.py`, `exam_runner.js`):** Exam scheduling, question builder with per-question mark weights, optimistic-locking Publish/Close controls, and a live exam runner with a server-synced countdown timer, question palette, AJAX auto-save (`sp_save_student_answer`), and automatic submission on expiry (`sp_submit_exam_attempt`).
6. **Result Module (`app/blueprints/results.py`):** Trigger-driven evaluation (`trg_auto_evaluate_attempt`), grade computation (`fn_calculate_grade`), student academic transcripts (`fn_get_student_transcript`), and post-submission question-by-question answer review.
7. **Report Module (`app/blueprints/results.py`):** Student-wise (`vw_student_results`), course-wise (`vw_course_result_summary`), and exam-wise (`vw_exam_analytics`) reports with filters, printable stylesheet (`@media print`), and CSV export (`/reports/export.csv`).
8. **Security Module (`app/security.py`, `sql/05_security_rls.sql`):** End-to-end RBAC, CSRF enforcement, PostgreSQL role switching (`SET LOCAL ROLE`), and RLS isolation.
9. **Database Management Module (`app/blueprints/dba.py`, `dba_console.js`):** Live `EXPLAIN ANALYZE` benchmarks, multi-threaded lock/concurrency simulator, storage/index diagnostics, and `pg_dump`/`pg_restore` backup manager.

---

## 6. Testing, Concurrency & Performance Verification

### 6.1 Automated Test Suite (`pytest -v`)
All **9 automated tests** passed (`9 passed in 30.42s`) against live PostgreSQL:
- `tests/test_schema_triggers.py`: Verified `fn_calculate_grade`, `CHECK` constraint rejection (`chk_exam_window`), automatic grading on `sp_submit_exam_attempt` (`GRADED`, `6.0/12.0`, `50.0%`, `D`, `PASSED`), and `trg_prevent_answer_mutation_after_submit` blocking post-submit edits.
- `tests/test_concurrency.py`: Launched 8 concurrent `sp_start_exam_attempt` threads on a `max_attempts = 1` exam (all resolved to the same single `attempt_id`) followed by 6 simultaneous `sp_submit_exam_attempt` calls, producing exactly `1` row in `results`.
- `tests/test_rbac_security.py`: Verified PostgreSQL `oerps_student` role is blocked (`InsufficientPrivilege`) from reading `question_options.is_correct` or updating `results`, RLS hides other students' `exam_attempts`, and Flask redirects unauthenticated `/admin/dashboard` access.
- `tests/test_api_workflows.py`: Verified end-to-end HTTP login and workflows for Admin (`/admin/dashboard`, `/dba/console`, `/dba/explain`), Teacher (`/questions/`, `/reports`), and Student (`/student/exam/1/start`).

### 6.2 Concurrency Stress Test (`scripts/concurrency_demo.py`)
5 concurrent student threads (`student_id` 4–8) started, answered, and submitted `CSL-470 Midterm Practical Assessment` simultaneously with zero deadlocks:
- Student 6: `Attempt 5 GRADED in 2163.58 ms`
- Student 5: `Attempt 6 GRADED in 2195.33 ms`
- Student 7: `Attempt 9 GRADED in 2225.35 ms`
- Student 4: `Attempt 7 GRADED in 2259.32 ms`
- Student 8: `Attempt 8 GRADED in 2285.01 ms`

*(Note: During initial testing, a lock-upgrade deadlock occurred when concurrent transactions held `FOR SHARE` on `exams` before upgrading to `UPDATE exams SET status = 'ACTIVE'`. Removing the unnecessary `FOR SHARE` and relying on `pg_advisory_xact_lock` + PostgreSQL's `FOR KEY SHARE`/`FOR NO KEY UPDATE` separation eliminated the deadlock completely.)*

### 6.3 Query Optimization (`EXPLAIN ANALYZE` on Live Railway PostgreSQL)
Benchmark **Student Lookup by Indexed Registration No (`idx_students_reg_no`)**:
- `Nested Loop (cost=0.29..16.39 rows=1 width=598) (actual time=0.034..0.034 rows=1.00 loops=1)`
- `Index Scan using idx_students_reg_no on students s` (`registration_no = '02-134232-037'`)
- `Index Scan using departments_pkey on departments d` (`department_id = s.department_id`)
- `Buffers: shared hit=4` | **Planning Time:** `0.641 ms` | **Execution Time:** `0.072 ms`

### 6.4 Backup & Live Deployment Verification
- **Backup (`scripts/backup_restore.py`):** Executed `pg_dump --format=custom --compress=6`, generating `oerps_backup_20261201_230819.dump` (`111,411` bytes).
- **24/7 Cloud Deployment (Railway):** Deployed `oerps-web` (`Dockerfile` + Gunicorn on port `8000`) connected to managed `Postgres` in project `oerps-csl470`. Verified live at `https://oerps-web-production.up.railway.app` across `/login`, Student portal (`AyehsaAhmedClass6` / `Ayesha Ahmed Class 6`), and Admin `/dba/console`.

---

## 7. Conclusion & Future Enhancements

The **Online Examination and Result Processing System** fulfills all functional and Advance Databases Lab (`CSL-470`) objectives by combining a clean multi-role web application with rigorous database engineering—3NF normalization, indexing, ACID transaction management, deadlock-free concurrency control, trigger-automated grading, least-privilege RLS security, `pg_dump`/`pg_restore` recovery, and live query-plan diagnostics.

**Future Enhancements:**
- Support for subjective/essay questions with rubric-based manual grading workflows.
- Randomized question/option shuffling per student attempt and CSV/Excel bulk question bank import.
- Automated scheduled backups to S3-compatible object storage and active-active multi-region read replicas.
