-- Menu App on Supabase: every step, in order
-- Run in the Supabase SQL Editor.

-- 1. Menu table and sample dishes
create table dishes (
  id bigint generated always as identity primary key,
  name text not null,
  category text not null,
  price numeric(6,2) not null,
  is_vegetarian boolean default true,
  spice_level int check (spice_level between 0 and 5),
  available boolean default true
);

insert into dishes (name, category, price, spice_level) values
  ('Paneer Tikka',  'Starter', 12.99, 3),
  ('Masala Dosa',   'Main',    11.49, 2),
  ('Chana Masala',  'Main',    10.99, 3),
  ('Dal Makhani',   'Main',    11.99, 1),
  ('Pav Bhaji',     'Street',   9.49, 3),
  ('Veg Biryani',   'Main',    13.49, 2),
  ('Gulab Jamun',   'Dessert',  5.99, 0),
  ('Mango Lassi',   'Drink',    4.99, 0);

-- 2. Similarity search with pgvector
create extension if not exists vector with schema extensions;

alter table dishes add column flavor vector(4);  -- [spicy, sweet, creamy, tangy]

update dishes set flavor = '[0.6, 0.1, 0.4, 0.5]' where name = 'Paneer Tikka';
update dishes set flavor = '[0.4, 0.1, 0.2, 0.4]' where name = 'Masala Dosa';
update dishes set flavor = '[0.6, 0.1, 0.2, 0.6]' where name = 'Chana Masala';
update dishes set flavor = '[0.2, 0.1, 0.9, 0.2]' where name = 'Dal Makhani';
update dishes set flavor = '[0.6, 0.2, 0.4, 0.5]' where name = 'Pav Bhaji';
update dishes set flavor = '[0.5, 0.1, 0.2, 0.3]' where name = 'Veg Biryani';
update dishes set flavor = '[0.0, 1.0, 0.5, 0.0]' where name = 'Gulab Jamun';
update dishes set flavor = '[0.0, 0.8, 0.8, 0.2]' where name = 'Mango Lassi';

-- Dishes most similar to Gulab Jamun (smaller distance = more similar)
select name,
       round((flavor <-> (select flavor from dishes where name = 'Gulab Jamun'))::numeric, 2) as distance
from dishes
where name <> 'Gulab Jamun'
order by distance
limit 3;

-- 3. Row Level Security
grant select, insert, update on public.dishes to anon, authenticated;  -- for testing only
alter table dishes enable row level security;

create policy "Anyone can view available dishes"
on dishes for select
to anon, authenticated
using (available = true);

update dishes set available = false where name = 'Veg Biryani';

-- Test as a customer: expect 7 dishes, no Veg Biryani
begin;
set local role anon;
select name from dishes;
rollback;

-- Customer update: succeeds with 0 rows changed (silent)
begin;
set local role anon;
update dishes set price = 1.00 where name = 'Paneer Tikka';
rollback;

-- Customer insert: fails with a row-level security error
begin;
set local role anon;
insert into dishes (name, category, price) values ('Fake Dish', 'Main', 0.99);
rollback;

-- 4. Performance: EXPLAIN before and after an index
insert into dishes (name, category, price, spice_level)
select 'Test dish ' || g,
       (array['Starter','Main','Street','Dessert','Drink'])[1 + g % 5],
       9.99, g % 6
from generate_series(1, 100000) g;

explain analyze select name, price from dishes where name = 'Test dish 77777';  -- Seq Scan

create index dishes_name_idx on dishes (name);
explain analyze select name, price from dishes where name = 'Test dish 77777';  -- Index Scan

delete from dishes where name like 'Test dish %';

-- 5. Version and extensions
select version();
select count(*) from pg_available_extensions;
