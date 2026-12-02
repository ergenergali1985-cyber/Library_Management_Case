BEGIN;
CREATE SCHEMA library08;
SET LOCAL search_path TO library08, public;

CREATE TABLE branches (
    id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name text NOT NULL UNIQUE,
    address text NOT NULL
);
CREATE TABLE employees (
    id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    branch_id integer NOT NULL REFERENCES branches(id),
    full_name text NOT NULL,
    active boolean NOT NULL DEFAULT true
);
CREATE TABLE readers (
    id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    card_no text NOT NULL UNIQUE,
    full_name text NOT NULL CHECK (btrim(full_name) <> ''),
    registered_on date NOT NULL DEFAULT CURRENT_DATE,
    active boolean NOT NULL DEFAULT true
);
CREATE TABLE publishers (
    id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name text NOT NULL UNIQUE
);
CREATE TABLE categories (
    id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name text NOT NULL UNIQUE
);
CREATE TABLE authors (
    id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    full_name text NOT NULL
);
CREATE TABLE books (
    id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    isbn text NOT NULL UNIQUE,
    title text NOT NULL,
    publisher_id integer NOT NULL REFERENCES publishers(id),
    category_id integer NOT NULL REFERENCES categories(id),
    publication_year integer NOT NULL CHECK (publication_year BETWEEN 1400 AND 2100)
);
CREATE TABLE book_authors (
    book_id integer NOT NULL REFERENCES books(id),
    author_id integer NOT NULL REFERENCES authors(id),
    PRIMARY KEY (book_id, author_id)
);
CREATE TABLE book_copies (
    id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    book_id integer NOT NULL REFERENCES books(id),
    branch_id integer NOT NULL REFERENCES branches(id),
    inventory_no text NOT NULL UNIQUE,
    condition text NOT NULL DEFAULT 'good' CHECK (condition IN ('good','repair','lost')),
    last_inventory_on date
);
CREATE TABLE borrowings (
    id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    copy_id integer NOT NULL REFERENCES book_copies(id),
    reader_id integer NOT NULL REFERENCES readers(id),
    employee_id integer NOT NULL REFERENCES employees(id),
    borrowed_on date NOT NULL,
    due_on date NOT NULL CHECK (due_on >= borrowed_on),
    closed_on date CHECK (closed_on >= borrowed_on)
);
CREATE TABLE reservations (
    id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    reader_id integer NOT NULL REFERENCES readers(id),
    book_id integer NOT NULL REFERENCES books(id),
    branch_id integer NOT NULL REFERENCES branches(id),
    reserved_on date NOT NULL DEFAULT CURRENT_DATE,
    status text NOT NULL DEFAULT 'waiting' CHECK (status IN ('waiting','fulfilled','cancelled'))
);
CREATE TABLE returns (
    id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    borrowing_id integer NOT NULL UNIQUE REFERENCES borrowings(id),
    employee_id integer NOT NULL REFERENCES employees(id),
    returned_on date NOT NULL
);
CREATE TABLE fines (
    id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    return_id integer NOT NULL UNIQUE REFERENCES returns(id),
    late_days integer NOT NULL CHECK (late_days > 0),
    daily_rate_kzt integer NOT NULL DEFAULT 100 CHECK (daily_rate_kzt > 0),
    amount_kzt bigint GENERATED ALWAYS AS (late_days::bigint * daily_rate_kzt) STORED
);
CREATE TABLE payments (
    id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    fine_id integer NOT NULL REFERENCES fines(id),
    employee_id integer NOT NULL REFERENCES employees(id),
    paid_on date NOT NULL,
    amount_kzt bigint NOT NULL CHECK (amount_kzt > 0)
);
CREATE UNIQUE INDEX borrowings_one_open_per_copy ON borrowings(copy_id) WHERE closed_on IS NULL;
CREATE UNIQUE INDEX reservations_one_waiting ON reservations(reader_id,book_id,branch_id) WHERE status='waiting';
CREATE INDEX borrowings_reader_idx ON borrowings(reader_id);
CREATE INDEX reservations_queue_idx ON reservations(book_id,branch_id,reserved_on,id) WHERE status='waiting';
CREATE INDEX payments_fine_idx ON payments(fine_id);
COMMIT;
