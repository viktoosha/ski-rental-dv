-- Variant 15: ski rental. Run in a new database.
CREATE SCHEMA IF NOT EXISTS ski_3nf;
SET search_path TO ski_3nf;
-- Customers and categories are independent reference data.
CREATE TABLE customer (
  customer_id INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  customer_no TEXT NOT NULL UNIQUE,
  full_name TEXT NOT NULL, phone TEXT NOT NULL
);
CREATE TABLE equipment_type (
  type_id INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  type_code TEXT NOT NULL UNIQUE, type_name TEXT NOT NULL
);
-- Each inventory unit belongs to one category.
CREATE TABLE equipment (
  equipment_id INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  inventory_no TEXT NOT NULL UNIQUE,
  type_id INT NOT NULL REFERENCES equipment_type,
  size_label TEXT NOT NULL,
  condition_name TEXT NOT NULL
);
-- Rental header: one customer, one issue date.
CREATE TABLE rental (
  rental_id INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  rental_no TEXT NOT NULL UNIQUE,
  customer_id INT NOT NULL REFERENCES customer,
  issued_at TIMESTAMP NOT NULL,
  status TEXT NOT NULL CHECK (status IN ('OPEN','CLOSED'))
);
-- One unit per rental line, price is historical.
CREATE TABLE rental_item (
  rental_id INT REFERENCES rental,
  equipment_id INT REFERENCES equipment,
  planned_hours INT NOT NULL CHECK (planned_hours > 0),
  hourly_rate NUMERIC(10,2) NOT NULL CHECK (hourly_rate >= 0),
  returned_at TIMESTAMP,
  PRIMARY KEY (rental_id,equipment_id)
);
INSERT INTO customer(customer_no,full_name,phone) VALUES
('C001','Ирина Соколова','+70000000001'),
('C002','Павел Орлов','+70000000002');
INSERT INTO equipment_type(type_code,type_name) VALUES
('SKI','Лыжи'),('BOOT','Ботинки');
INSERT INTO equipment(inventory_no,type_id,size_label,condition_name) VALUES
('S001',1,'160 cm','GOOD'),('B001',2,'40','GOOD'),
('S002',1,'170 cm','GOOD');
INSERT INTO rental(rental_no,customer_id,issued_at,status) VALUES
('R001',1,'2026-01-10 10:00','CLOSED'),
('R002',2,'2026-01-10 12:00','OPEN');
INSERT INTO rental_item VALUES
(1,1,3,300,'2026-01-10 13:00'),
(1,2,3,150,'2026-01-10 13:00'),(2,3,2,350,NULL);
-- Planned amount by rental.
SELECT r.rental_no,c.full_name,
       SUM(i.planned_hours*i.hourly_rate) AS planned_amount
FROM ski_3nf.rental r JOIN ski_3nf.customer c USING(customer_id)
JOIN ski_3nf.rental_item i USING(rental_id)
GROUP BY r.rental_no,c.full_name ORDER BY r.rental_no;
