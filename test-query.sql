-- Test query for the mysql-query-review skill.
-- Goal: list the top-selling products in the 'Electronics' category this month,
-- with their supplier name and number of orders.

select *, (select count(*) from order_items oi where oi.product_id = p.id) as order_count
from products p, suppliers s
where p.supplier_id = s.id
and p.category = 'Electronics'
and DATE_FORMAT(p.created_at, '%Y-%m') = '2026-12'
and p.name like '%phone%'
and p.discontinued != NULL
group by p.supplier_id
order by order_count desc;
