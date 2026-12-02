BEGIN;
SET LOCAL search_path TO library08, public;

CREATE FUNCTION open_reader_card(p_card text,p_name text)
RETURNS integer LANGUAGE plpgsql SET search_path TO library08,public AS $$
DECLARE new_id integer;
BEGIN
    INSERT INTO readers(card_no,full_name) VALUES (upper(btrim(p_card)),btrim(p_name))
      RETURNING id INTO new_id;
    RETURN new_id;
END $$;

CREATE FUNCTION issue_book(p_copy integer,p_reader integer,p_employee integer,p_day date DEFAULT CURRENT_DATE)
RETURNS integer LANGUAGE plpgsql SET search_path TO library08,public AS $$
DECLARE cp book_copies%ROWTYPE; queued reservations%ROWTYPE; new_id integer;
BEGIN
    SELECT * INTO cp FROM book_copies WHERE id=p_copy FOR UPDATE;
    IF NOT FOUND OR cp.condition<>'good' THEN RAISE EXCEPTION 'Дана беруге жарамсыз'; END IF;
    IF NOT EXISTS(SELECT 1 FROM readers WHERE id=p_reader AND active) THEN
        RAISE EXCEPTION 'Оқырман билеті белсенді емес';
    END IF;
    IF NOT EXISTS(SELECT 1 FROM employees WHERE id=p_employee AND branch_id=cp.branch_id AND active) THEN
        RAISE EXCEPTION 'Қызметкер осы филиалға тіркелмеген';
    END IF;
    IF EXISTS(SELECT 1 FROM borrowings WHERE copy_id=p_copy AND closed_on IS NULL) THEN
        RAISE EXCEPTION 'Дана басқа оқырманда';
    END IF;
    SELECT * INTO queued FROM reservations
     WHERE book_id=cp.book_id AND branch_id=cp.branch_id AND status='waiting' AND reserved_on<=p_day
     ORDER BY reserved_on,id LIMIT 1 FOR UPDATE;
    IF FOUND AND queued.reader_id<>p_reader THEN RAISE EXCEPTION 'Кезекте басқа оқырман тұр'; END IF;
    INSERT INTO borrowings(copy_id,reader_id,employee_id,borrowed_on,due_on)
    VALUES (p_copy,p_reader,p_employee,p_day,p_day+14) RETURNING id INTO new_id;
    IF queued.id IS NOT NULL THEN UPDATE reservations SET status='fulfilled' WHERE id=queued.id; END IF;
    RETURN new_id;
END $$;

CREATE FUNCTION return_book(p_borrowing integer,p_employee integer,p_day date DEFAULT CURRENT_DATE)
RETURNS integer LANGUAGE plpgsql SET search_path TO library08,public AS $$
DECLARE loan borrowings%ROWTYPE; loc integer; new_id integer; days_late integer;
BEGIN
    SELECT * INTO loan FROM borrowings WHERE id=p_borrowing FOR UPDATE;
    IF NOT FOUND OR loan.closed_on IS NOT NULL THEN RAISE EXCEPTION 'Ашық берілім табылмады'; END IF;
    IF p_day<loan.borrowed_on THEN RAISE EXCEPTION 'Қайтару күні берілген күннен ерте'; END IF;
    SELECT branch_id INTO loc FROM book_copies WHERE id=loan.copy_id FOR UPDATE;
    IF NOT EXISTS(SELECT 1 FROM employees WHERE id=p_employee AND branch_id=loc AND active) THEN
        RAISE EXCEPTION 'Қызметкер осы филиалға тіркелмеген';
    END IF;
    INSERT INTO returns(borrowing_id,employee_id,returned_on)
    VALUES (p_borrowing,p_employee,p_day) RETURNING id INTO new_id;
    UPDATE borrowings SET closed_on=p_day WHERE id=p_borrowing;
    days_late:=p_day-loan.due_on;
    IF days_late>0 THEN INSERT INTO fines(return_id,late_days) VALUES(new_id,days_late); END IF;
    RETURN new_id;
END $$;

CREATE FUNCTION inventory_copy(p_copy integer,p_branch integer,p_condition text,p_day date DEFAULT CURRENT_DATE)
RETURNS void LANGUAGE plpgsql SET search_path TO library08,public AS $$
BEGIN
    PERFORM 1 FROM book_copies WHERE id=p_copy AND branch_id=p_branch FOR UPDATE;
    IF NOT FOUND THEN RAISE EXCEPTION 'Дана филиалда тіркелмеген'; END IF;
    IF EXISTS(SELECT 1 FROM borrowings WHERE copy_id=p_copy AND closed_on IS NULL) THEN
        RAISE EXCEPTION 'Дана әлі оқырманда';
    END IF;
    UPDATE book_copies SET condition=p_condition,last_inventory_on=p_day WHERE id=p_copy;
END $$;

CREATE FUNCTION pay_fine(p_fine integer,p_employee integer,p_amount bigint,p_day date DEFAULT CURRENT_DATE)
RETURNS integer LANGUAGE plpgsql SET search_path TO library08,public AS $$
DECLARE assessed bigint; received bigint; ret_day date; new_id integer;
BEGIN
    SELECT f.amount_kzt,r.returned_on INTO assessed,ret_day FROM fines f
      JOIN returns r ON r.id=f.return_id WHERE f.id=p_fine FOR UPDATE OF f;
    IF NOT FOUND THEN RAISE EXCEPTION 'Айыппұл табылмады'; END IF;
    IF NOT EXISTS(SELECT 1 FROM employees WHERE id=p_employee AND active) THEN
        RAISE EXCEPTION 'Қызметкер белсенді емес';
    END IF;
    SELECT COALESCE(SUM(amount_kzt),0) INTO received FROM payments WHERE fine_id=p_fine;
    IF p_amount IS NULL OR p_amount<=0 OR p_amount>assessed-received OR p_day IS NULL OR p_day<ret_day THEN
        RAISE EXCEPTION 'Төлем сомасы немесе күні жарамсыз';
    END IF;
    INSERT INTO payments(fine_id,employee_id,amount_kzt,paid_on)
    VALUES (p_fine,p_employee,p_amount,p_day) RETURNING id INTO new_id;
    RETURN new_id;
END $$;

CREATE VIEW copy_inventory AS
SELECT c.id,c.inventory_no,b.title,br.name AS branch,c.condition,c.last_inventory_on,
       CASE WHEN x.id IS NOT NULL THEN 'borrowed'
            WHEN c.condition='good' THEN 'available' ELSE c.condition END AS availability
FROM book_copies c JOIN books b ON b.id=c.book_id JOIN branches br ON br.id=c.branch_id
LEFT JOIN borrowings x ON x.copy_id=c.id AND x.closed_on IS NULL;

CREATE VIEW fine_balances AS
SELECT f.id,f.return_id,f.amount_kzt,COALESCE(p.paid_kzt,0) AS paid_kzt,
       f.amount_kzt-COALESCE(p.paid_kzt,0) AS balance_kzt
FROM fines f LEFT JOIN (SELECT fine_id,SUM(amount_kzt) AS paid_kzt FROM payments GROUP BY fine_id) p
ON p.fine_id=f.id;
COMMIT;
