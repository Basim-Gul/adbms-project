# Online Examination and Result Processing System (OERPS)

https://oerps-web-production.up.railway.app 

**Course:** Advance Databases Lab (`CSL-470`) — BS (CS) 7B, Bahria University (Karachi Campus)  
**Group Members:**
- Ayesha Ahmed Class 6 (`02-134232-037`) — Student/Teacher Management, ERD & Schema Design
- Basim Khurram Gul (`02-134232-052`) — Examination/Question Bank, Transactions & Concurrency Control
- Maryam Bano (`02-134232-007`) — Result Processing, Reports, DB Security, Backup & Recovery, Testing

---

## Tech Stack
- **Database:** PostgreSQL 15+ (SQL, PL/pgSQL, Row-Level Security, `pg_dump`/`pg_restore`)
- **Backend:** Python 3.11+ & Flask (`psycopg` 3 + `psycopg_pool`, parameterized SQL & stored procedures)
- **Frontend:** HTML5, CSS3, Vanilla JavaScript (live exam countdown timer, AJAX auto-save, DBA console)

## Advanced Database Concepts Implemented
1. **3NF Normalized Schema (`sql/01_schema.sql`)**: 17 relational tables with `PK`, `FK`, `UNIQUE`, `CHECK`, and `NOT NULL` constraints.
2. **Indexing & File Organization (`sql/02_indexes.sql`)**: B-Tree, composite, partial (`WHERE status = 'IN_PROGRESS'`), and `GIN` (`JSONB`) indexes, `fillfactor = 85` on `student_answers`, and physical `CLUSTER`.
3. **PL/pgSQL Programming (`sql/03_plpgsql.sql`, `sql/04_triggers_views.sql`)**:
   - Functions: `fn_calculate_grade`, `fn_check_exam_eligibility`, `fn_get_student_transcript`
   - Stored Procedures: `sp_enroll_student`, `sp_start_exam_attempt`, `sp_save_student_answer`, `sp_submit_exam_attempt`
   - Triggers: `trg_auto_evaluate_attempt`, `trg_prevent_answer_mutation_after_submit`, `trg_audit_results`, `trg_*_updated_at`
   - Views: `vw_student_exam_options`, `vw_student_results`, `vw_course_result_summary`, `vw_exam_analytics`
4. **Transactions & Concurrency Control**: Explicit `BEGIN/COMMIT/ROLLBACK`, `READ COMMITTED` / `REPEATABLE READ` / `SERIALIZABLE` isolation, `pg_advisory_xact_lock`, `SELECT ... FOR UPDATE`, and optimistic `version` locking.
5. **Security & RBAC (`sql/05_security_rls.sql`)**: PBKDF2-SHA256 password hashing, CSRF protection, Flask `@role_required`, PostgreSQL roles (`oerps_admin`, `oerps_teacher`, `oerps_student`), and Row-Level Security (`RLS`) policies.
6. **Backup, Recovery & Replication (`scripts/backup_restore.py`, `sql/07_replication_setup.sql`, `docker-compose.yml`)**: `pg_dump`/`pg_restore` UI & CLI with `backup_logs`, plus Primary + Read-Replica routing support.

---

## Setup & Running Locally

### 1. Prerequisites
Install **Python 3.11+** and **PostgreSQL 15+** (or run PostgreSQL via `docker compose up -d`).

Create the database in PostgreSQL:
```sql
CREATE DATABASE oerps_db;
```

### 2. Install Python Dependencies
```powershell
python -m venv .venv
.\.venv\Scripts\Activate.ps1
pip install -r requirements.txt
copy .env.example .env
# Edit .env if your PostgreSQL password differs from `postgres`
```

### 3. Initialize Schema, PL/pgSQL, Security & Seed Data
```powershell
python scripts/init_db.py
```

### 4. Start the Web Application
```powershell
python run.py
```
Open `http://127.0.0.1:5000` in your browser.

### Demo Credentials
| Role | Username | Password |
| :--- | :--- | :--- |
| **Admin** | `admin` | `admin123` |
| **Teacher** | `fasiha` | `teacher123` |
| **Student** | `AyehsaAhmedClass6` | `student123` |

### 5. Run Automated Tests & Concurrency Demo
```powershell
pytest -v
python scripts/concurrency_demo.py
```
