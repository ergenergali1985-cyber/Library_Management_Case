-- A01. Ең көп берілген кітаптар.
SELECT b.title,COUNT(*) AS loan_count
FROM library08.borrowings l
JOIN library08.book_copies c ON c.id=l.copy_id JOIN library08.books b ON b.id=c.book_id
GROUP BY b.id ORDER BY loan_count DESC,b.id LIMIT 10;

-- A02. Әр бірлескен авторға кітаптың толық берілім саны есептеледі.
SELECT a.full_name,COUNT(*) AS loan_count
FROM library08.borrowings l JOIN library08.book_copies c ON c.id=l.copy_id
JOIN library08.book_authors ba ON ba.book_id=c.book_id
JOIN library08.authors a ON a.id=ba.author_id
GROUP BY a.id ORDER BY loan_count DESC,a.id LIMIT 10;

-- A03. Есеп күніне қайтарылмаған және мерзімі өткен даналар.
WITH report AS (SELECT DATE '2026-12-01' AS as_of)
SELECT l.id,b.title,c.inventory_no,r.full_name,l.due_on,
       report.as_of-l.due_on AS days_late
FROM library08.borrowings l JOIN library08.book_copies c ON c.id=l.copy_id
JOIN library08.books b ON b.id=c.book_id JOIN library08.readers r ON r.id=l.reader_id
CROSS JOIN report
WHERE l.borrowed_on<=report.as_of AND l.due_on<report.as_of
  AND (l.closed_on IS NULL OR l.closed_on>report.as_of)
ORDER BY days_late DESC,l.id;

-- A04. Есептелген айыппұл, нақты төлем және төленбеген қалдық.
SELECT COALESCE(SUM(amount_kzt),0) AS assessed_kzt,
       COALESCE(SUM(paid_kzt),0) AS received_kzt,
       COALESCE(SUM(balance_kzt),0) AS outstanding_kzt
FROM library08.fine_balances;

-- A05. Филиал бойынша түгендеу.
SELECT branch,COUNT(*) AS total,
       COUNT(*) FILTER (WHERE availability='available') AS available,
       COUNT(*) FILTER (WHERE availability='borrowed') AS borrowed,
       COUNT(*) FILTER (WHERE availability='repair') AS repair,
       COUNT(*) FILTER (WHERE availability='lost') AS lost
FROM library08.copy_inventory GROUP BY branch ORDER BY branch;
