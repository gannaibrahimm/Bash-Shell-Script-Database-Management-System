# Bash Shell Script DBMS

A command-line Database Management System built entirely in Bash, using a file-system-based architecture — databases and tables are represented as directories and files on disk, with a SQL-like interface layered on top.

## Features

- CRUD operations (Create, Read, Update, Delete) on databases and tables
- Data type validation on inserted values
- Primary key validation to prevent duplicate keys
- SQL-like command interface for interacting with the database
- Optional GUI-style menu interface

## Project structure

- `dbms.sh` — main entry point / core DBMS logic
- `database.sh` — database-level operations (create, drop, list databases)
- `table.sh` — table-level operations (create, insert, update, delete, select)
- `sql_mode.sh` — SQL-like command parser and interface
- `gui.sh` — menu-driven interface for interacting with the DBMS

## Requirements

- A Unix-like shell environment (Linux, macOS, or WSL/Git Bash on Windows)
- Bash 4+

## How to run

```bash
bash dbms.sh
```

This launches the main DBMS interface, from which you can create databases, create tables, and perform CRUD operations either through the menu (`gui.sh`) or the SQL-like command mode (`sql_mode.sh`).

## Example usage

```bash
# Inside the DBMS interface:
CREATE DATABASE school
USE school
CREATE TABLE students (id INT PRIMARY KEY, name STRING, age INT)
INSERT INTO students VALUES (1, "Ganna", 21)
SELECT * FROM students
```

*(Adjust the example above to match your actual supported syntax.)*

## Notes

- Data is persisted as files/directories on disk — no external database engine required.
- Primary key and data type constraints are enforced at the application (Bash script) level, not by an underlying database system.