BEGIN;
SET LOCAL search_path TO library08, public;
INSERT INTO branches(name,address) VALUES
  ('Орталық кітапхана','Абай даңғылы, 12'),('Алатау филиалы','Достық көшесі, 21'),('Жетісу филиалы','Жібек жолы көшесі, 30');
INSERT INTO employees(branch_id,full_name) VALUES
  (1,'Айдана Қасымова'),(2,'Асан Ермеков'),(3,'Аружан Сапарова');
INSERT INTO readers(card_no,full_name,registered_on)
SELECT 'R-'||lpad(i::text,4,'0'),'Оқырман '||lpad(i::text,2,'0'),DATE '2025-01-01'+i
FROM generate_series(1,40) AS g(i) ORDER BY i;
INSERT INTO publishers(name) VALUES ('Қала баспасы'),('Білім баспасы'),('Жас оқырман');
INSERT INTO categories(name) VALUES ('Көркем әдебиет'),('Тарих'),('Ғылым'),('Ақпараттық технологиялар');
INSERT INTO authors(full_name) VALUES ('Айбек Нұрлан'),('Мәдина Ермек'),('Самат Әли'),('Аружан Серік'),
 ('Дана Болат'),('Ермек Асан'),('Асыл Қанат'),('Айша Мұрат');
INSERT INTO books(isbn,title,publisher_id,category_id,publication_year)
SELECT '978-CASE08-'||lpad(i::text,3,'0'), title,
       1+(i-1)%3,1+(i-1)%4,2010+i%15
FROM unnest(ARRAY[
 'Қала шежіресі','Ғылымға алғашқы қадам','Дала тарихы','SQL негіздері',
 'Тау ізі','Көне қалалар','Жұлдыздар әлемі','Python тәжірибесі',
 'Өзен жағасы','Қазақ хандығы','Табиғат құпиясы','Дерекқор жобалау',
 'Жазғы аялдама','Ұлы Жібек жолы','Жарық пен дыбыс','Веб негіздері',
 'Күзгі хаттар','Тарихи карталар','Жер және ғарыш','Алгоритмдер',
 'Ақ қар','Мұражай жолсерігі','Экология негіздері','Ақпаратты іздеу'
]) WITH ORDINALITY AS x(title,i) ORDER BY i;
INSERT INTO book_authors SELECT id,1+(id-1)%8 FROM books;
INSERT INTO book_authors VALUES (4,1),(8,2),(12,3),(16,4);
INSERT INTO book_copies(book_id,branch_id,inventory_no,last_inventory_on)
SELECT b.id,1+(b.id+k-2)%3,'INV-'||lpad((2*b.id+k-2)::text,4,'0'),DATE '2026-11-10'
FROM books b CROSS JOIN generate_series(1,2) AS g(k) ORDER BY b.id,k;
-- Base history has finished loans plus open loans on a fixed reporting date.
WITH past AS (
  SELECT c.id AS copy_id,c.branch_id,n,(DATE '2026-08-01'+(n-1)*25+(c.id%5)) AS starts
  FROM book_copies c CROSS JOIN generate_series(1,3) AS g(n)
  WHERE c.id<=24 OR (c.id<=36 AND n<=2) OR (c.id<=42 AND n=1)
)
INSERT INTO borrowings(copy_id,reader_id,employee_id,borrowed_on,due_on,closed_on)
SELECT copy_id,1+(copy_id+n*7)%40,branch_id,starts,starts+14,
       starts+CASE WHEN (copy_id+n)%4=0 THEN 15+(copy_id%6) ELSE 8+(copy_id%5) END
FROM past ORDER BY copy_id,n;
INSERT INTO returns(borrowing_id,employee_id,returned_on)
SELECT id,employee_id,closed_on FROM borrowings ORDER BY id;
INSERT INTO fines(return_id,late_days)
SELECT r.id,r.returned_on-b.due_on FROM returns r JOIN borrowings b ON b.id=r.borrowing_id
WHERE r.returned_on>b.due_on ORDER BY r.id;
INSERT INTO payments(fine_id,employee_id,paid_on,amount_kzt)
SELECT f.id,r.employee_id,r.returned_on+2,CASE WHEN f.id%3=0 THEN f.amount_kzt/2 ELSE f.amount_kzt END
FROM fines f JOIN returns r ON r.id=f.return_id WHERE f.id%5<>0 ORDER BY f.id;
INSERT INTO borrowings(copy_id,reader_id,employee_id,borrowed_on,due_on)
SELECT id,1+(id*3)%40,branch_id,
       CASE WHEN id<=10 THEN DATE '2026-11-05'+id ELSE DATE '2026-11-17'+id-10 END,
       CASE WHEN id<=10 THEN DATE '2026-11-19'+id ELSE DATE '2026-12-01'+id-10 END
FROM book_copies WHERE id<=20 ORDER BY id;
INSERT INTO reservations(reader_id,book_id,branch_id,reserved_on)
SELECT id,book_id,branch_id,DATE '2026-11-29' FROM book_copies WHERE id IN (1,3,5,7,9,11);
UPDATE book_copies SET condition='repair' WHERE id=47;
UPDATE book_copies SET condition='lost' WHERE id=48;
COMMIT;
