-- Raw Data Vault: hubs, links and historized satellites.
CREATE SCHEMA IF NOT EXISTS ski_dv;
SET search_path TO ski_dv;
CREATE TABLE hub_customer (
  customer_hk BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  customer_no TEXT NOT NULL UNIQUE,
  load_dts TIMESTAMP NOT NULL, record_source TEXT NOT NULL
 );
CREATE TABLE sat_customer (
  customer_hk BIGINT REFERENCES hub_customer,
  load_dts TIMESTAMP NOT NULL, record_source TEXT NOT NULL,
  full_name TEXT NOT NULL, phone TEXT NOT NULL,
  PRIMARY KEY (customer_hk,load_dts)
 );
CREATE TABLE hub_equipment_type (
  equipment_type_hk BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  type_code TEXT NOT NULL UNIQUE,
  load_dts TIMESTAMP NOT NULL, record_source TEXT NOT NULL
 );
CREATE TABLE sat_equipment_type (
  equipment_type_hk BIGINT REFERENCES hub_equipment_type,
  load_dts TIMESTAMP NOT NULL, record_source TEXT NOT NULL,
  type_name TEXT NOT NULL,
  PRIMARY KEY (equipment_type_hk,load_dts)
 );
CREATE TABLE hub_equipment (
  equipment_hk BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  inventory_no TEXT NOT NULL UNIQUE,
  load_dts TIMESTAMP NOT NULL, record_source TEXT NOT NULL
 );
CREATE TABLE sat_equipment (
  equipment_hk BIGINT REFERENCES hub_equipment,
  load_dts TIMESTAMP NOT NULL, record_source TEXT NOT NULL,
  size_label TEXT NOT NULL, condition_name TEXT NOT NULL,
  PRIMARY KEY (equipment_hk,load_dts)
 );
CREATE TABLE hub_rental (
  rental_hk BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  rental_no TEXT NOT NULL UNIQUE,
  load_dts TIMESTAMP NOT NULL, record_source TEXT NOT NULL
 );
CREATE TABLE sat_rental (
  rental_hk BIGINT REFERENCES hub_rental,
  load_dts TIMESTAMP NOT NULL, record_source TEXT NOT NULL,
  issued_at TIMESTAMP NOT NULL, status TEXT NOT NULL,
  PRIMARY KEY (rental_hk,load_dts)
 );
CREATE TABLE link_rental_customer (
  link_hk BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  rental_hk BIGINT NOT NULL REFERENCES hub_rental,
  customer_hk BIGINT NOT NULL REFERENCES hub_customer,
  load_dts TIMESTAMP NOT NULL, record_source TEXT NOT NULL,
  UNIQUE (rental_hk,customer_hk)
 );
CREATE TABLE link_equipment_type_ref (
  link_hk BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  equipment_hk BIGINT NOT NULL REFERENCES hub_equipment,
  equipment_type_hk BIGINT NOT NULL REFERENCES hub_equipment_type,
  load_dts TIMESTAMP NOT NULL, record_source TEXT NOT NULL,
  UNIQUE (equipment_hk,equipment_type_hk)
 );
CREATE TABLE link_rental_item (
  link_hk BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  rental_hk BIGINT NOT NULL REFERENCES hub_rental,
  equipment_hk BIGINT NOT NULL REFERENCES hub_equipment,
  load_dts TIMESTAMP NOT NULL, record_source TEXT NOT NULL,
  UNIQUE (rental_hk,equipment_hk)
 );
CREATE TABLE sat_rental_item (
  link_hk BIGINT REFERENCES link_rental_item,
  load_dts TIMESTAMP NOT NULL, record_source TEXT NOT NULL,
  planned_hours INT NOT NULL, hourly_rate NUMERIC(10,2) NOT NULL,
  returned_at TIMESTAMP, PRIMARY KEY (link_hk,load_dts)
 );
-- Initial batch: fixed load timestamp for reproducibility.
INSERT INTO hub_customer(customer_no,load_dts,record_source)
SELECT customer_no, TIMESTAMP '2026-11-29 10:00','ski_3nf'
FROM ski_3nf.customer;
INSERT INTO sat_customer(customer_hk,load_dts,record_source,full_name, phone)
SELECT h.customer_hk,h.load_dts,h.record_source,s.full_name, s.phone
FROM hub_customer h JOIN ski_3nf.customer s USING(customer_no);
INSERT INTO hub_equipment_type(type_code,load_dts,record_source)
SELECT type_code, TIMESTAMP '2026-11-29 10:00','ski_3nf'
FROM ski_3nf.equipment_type;
INSERT INTO sat_equipment_type(equipment_type_hk,load_dts,record_source,type_name)
SELECT h.equipment_type_hk,h.load_dts,h.record_source,s.type_name
FROM hub_equipment_type h JOIN ski_3nf.equipment_type s USING(type_code);
INSERT INTO hub_equipment(inventory_no,load_dts,record_source)
SELECT inventory_no, TIMESTAMP '2026-11-29 10:00','ski_3nf'
FROM ski_3nf.equipment;
INSERT INTO sat_equipment(equipment_hk,load_dts,record_source,size_label, condition_name)
SELECT h.equipment_hk,h.load_dts,h.record_source,s.size_label, s.condition_name
FROM hub_equipment h JOIN ski_3nf.equipment s USING(inventory_no);
INSERT INTO hub_rental(rental_no,load_dts,record_source)
SELECT rental_no, TIMESTAMP '2026-11-29 10:00','ski_3nf'
FROM ski_3nf.rental;
INSERT INTO sat_rental(rental_hk,load_dts,record_source,issued_at, status)
SELECT h.rental_hk,h.load_dts,h.record_source,s.issued_at, s.status
FROM hub_rental h JOIN ski_3nf.rental s USING(rental_no);
INSERT INTO link_rental_customer(rental_hk,customer_hk,load_dts,record_source)
SELECT r.rental_hk,c.customer_hk,r.load_dts,'ski_3nf'
FROM ski_3nf.rental x JOIN hub_rental r USING(rental_no)
JOIN ski_3nf.customer y ON y.customer_id=x.customer_id
JOIN hub_customer c USING(customer_no);
INSERT INTO link_equipment_type_ref(equipment_hk,equipment_type_hk,load_dts,record_source)
SELECT e.equipment_hk,t.equipment_type_hk,e.load_dts,'ski_3nf'
FROM ski_3nf.equipment x JOIN hub_equipment e USING(inventory_no)
JOIN ski_3nf.equipment_type y ON y.type_id=x.type_id
JOIN hub_equipment_type t USING(type_code);
INSERT INTO link_rental_item(rental_hk,equipment_hk,load_dts,record_source)
SELECT r.rental_hk,e.equipment_hk,r.load_dts,'ski_3nf'
FROM ski_3nf.rental_item i
JOIN ski_3nf.rental x USING(rental_id)
JOIN ski_3nf.equipment y USING(equipment_id)
JOIN hub_rental r USING(rental_no)
JOIN hub_equipment e USING(inventory_no);
INSERT INTO sat_rental_item
SELECT l.link_hk,l.load_dts,l.record_source,
       i.planned_hours,i.hourly_rate,i.returned_at
FROM ski_3nf.rental_item i
JOIN ski_3nf.rental x USING(rental_id)
JOIN ski_3nf.equipment y USING(equipment_id)
JOIN hub_rental r USING(rental_no)
JOIN hub_equipment e USING(inventory_no)
JOIN link_rental_item l USING(rental_hk,equipment_hk);
-- Second batch: return of R002; retain previous version.
INSERT INTO sat_rental_item
SELECT l.link_hk,TIMESTAMP '2026-11-29 11:00','ski_3nf',
       s.planned_hours,s.hourly_rate,TIMESTAMP '2026-01-10 14:00'
FROM link_rental_item l JOIN hub_rental r USING(rental_hk)
JOIN sat_rental_item s USING(link_hk)
WHERE r.rental_no='R002';
INSERT INTO sat_rental
SELECT h.rental_hk,TIMESTAMP '2026-11-29 11:00','ski_3nf',
       s.issued_at,'CLOSED'
FROM hub_rental h JOIN sat_rental s USING(rental_hk)
WHERE h.rental_no='R002';
-- Latest version for each rental line.
WITH latest AS (
 SELECT DISTINCT ON (link_hk) * FROM ski_dv.sat_rental_item
 ORDER BY link_hk,load_dts DESC
 )
SELECT r.rental_no,SUM(s.planned_hours*s.hourly_rate) AS planned_amount
FROM ski_dv.hub_rental r JOIN ski_dv.link_rental_item l USING(rental_hk)
JOIN latest s USING(link_hk) GROUP BY r.rental_no ORDER BY r.rental_no;
-- History of R002.
SELECT r.rental_no,s.load_dts,s.status
FROM ski_dv.hub_rental r JOIN ski_dv.sat_rental s USING(rental_hk)
WHERE r.rental_no='R002' ORDER BY s.load_dts;
