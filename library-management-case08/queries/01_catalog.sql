-- Цифрлық каталог және филиал бойынша дана күйі.
SELECT b.id,b.title,p.name AS publisher,c.name AS category,
       string_agg(a.full_name,', ' ORDER BY a.id) AS authors
FROM library08.books b JOIN library08.publishers p ON p.id=b.publisher_id
JOIN library08.categories c ON c.id=b.category_id
LEFT JOIN library08.book_authors ba ON ba.book_id=b.id
LEFT JOIN library08.authors a ON a.id=ba.author_id
GROUP BY b.id,p.name,c.name
ORDER BY b.title;

SELECT * FROM library08.copy_inventory ORDER BY branch,inventory_no;
