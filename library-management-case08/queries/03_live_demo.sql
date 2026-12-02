-- Тұтас орындаңыз. Нәтижелерді бөлек көру үшін бір қойындыда жолдап іске қосыңыз.
BEGIN;
SELECT library08.open_reader_card('DEMO-08','Демонстрациялық оқырман') AS reader_id;
SELECT library08.issue_book(43,r.id,c.branch_id,DATE '2026-12-01') AS borrowing_id
FROM library08.readers r CROSS JOIN library08.book_copies c
WHERE r.card_no='DEMO-08' AND c.id=43;

SELECT library08.return_book(l.id,l.employee_id,DATE '2026-12-18') AS returned_id
FROM library08.borrowings l JOIN library08.readers r ON r.id=l.reader_id
WHERE r.card_no='DEMO-08' AND l.closed_on IS NULL;

SELECT library08.pay_fine(f.id,l.employee_id,200,DATE '2026-12-18') AS payment_id
FROM library08.fines f JOIN library08.returns x ON x.id=f.return_id
JOIN library08.borrowings l ON l.id=x.borrowing_id JOIN library08.readers r ON r.id=l.reader_id
WHERE r.card_no='DEMO-08';

SELECT c.inventory_no,ci.availability,l.borrowed_on,l.due_on,x.returned_on,
       f.late_days,fb.amount_kzt,fb.paid_kzt,fb.balance_kzt
FROM library08.borrowings l JOIN library08.readers r ON r.id=l.reader_id
JOIN library08.book_copies c ON c.id=l.copy_id JOIN library08.copy_inventory ci ON ci.id=c.id
JOIN library08.returns x ON x.borrowing_id=l.id JOIN library08.fines f ON f.return_id=x.id
JOIN library08.fine_balances fb ON fb.id=f.id WHERE r.card_no='DEMO-08';

SELECT library08.inventory_copy(c.id,c.branch_id,'repair',DATE '2026-12-18')
FROM library08.book_copies c WHERE c.id=43;
SELECT inventory_no,availability,last_inventory_on FROM library08.copy_inventory WHERE id=43;
ROLLBACK;
SELECT COUNT(*) AS demo_readers_after_rollback FROM library08.readers WHERE card_no='DEMO-08';
