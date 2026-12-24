

\create database project_db;

-- 1. Warehouses
CREATE TABLE warehouses (
    warehouse_id VARCHAR(20) PRIMARY KEY,
    warehouse_name VARCHAR(120) NOT NULL,
    city VARCHAR(80) NOT NULL,
    warehouse_type VARCHAR(40) NOT NULL,
    storage_capacity_units INTEGER NOT NULL CHECK (storage_capacity_units > 0),
    region VARCHAR(40) NOT NULL,
    opened_date DATE NOT NULL
);

-- 2. Suppliers
CREATE TABLE suppliers (
    supplier_id VARCHAR(20) PRIMARY KEY,
    supplier_name VARCHAR(120) NOT NULL,
    city VARCHAR(80) NOT NULL,
    supplier_category VARCHAR(40) NOT NULL,
    reliability_rating NUMERIC(3, 2) NOT NULL CHECK (reliability_rating >= 0 AND reliability_rating <= 5),
    contract_since DATE NOT NULL
);

-- 3. Staff
CREATE TABLE staff (
    staff_id VARCHAR(20) PRIMARY KEY,
    staff_name VARCHAR(120) NOT NULL,
    hire_date DATE NOT NULL,
    rating NUMERIC(3, 2) NOT NULL CHECK (rating >= 0 AND rating <= 5),
    employment_type VARCHAR(30) NOT NULL,
    is_active VARCHAR(10) NOT NULL CHECK (is_active IN ('Yes', 'No'))
);

-- 4. Vehicles
CREATE TABLE vehicles (
    vehicle_id VARCHAR(20) PRIMARY KEY,
    vehicle_type VARCHAR(40) NOT NULL,
    fuel_type VARCHAR(20) NOT NULL,
    max_payload_kg NUMERIC(10, 2) NOT NULL CHECK (max_payload_kg > 0),
    depot_warehouse_id VARCHAR(20) NOT NULL,
    last_service_date DATE NOT NULL,
    is_active VARCHAR(10) NOT NULL CHECK (is_active IN ('Yes', 'No')),
    CONSTRAINT fk_vehicles_depot_warehouse
        FOREIGN KEY (depot_warehouse_id)
        REFERENCES warehouses (warehouse_id)
        ON UPDATE CASCADE
        ON DELETE RESTRICT
);

-- 5. Purchase Orders
CREATE TABLE purchase_orders (
    po_id VARCHAR(20) PRIMARY KEY,
    warehouse_id VARCHAR(20) NOT NULL,
    supplier_id VARCHAR(20) NOT NULL,
    order_date DATE NOT NULL,
    product_category VARCHAR(50) NOT NULL,
    order_priority VARCHAR(20) NOT NULL,
    quantity_ordered INTEGER NOT NULL CHECK (quantity_ordered > 0),
    total_cost NUMERIC(14, 2) NOT NULL CHECK (total_cost >= 0),
    CONSTRAINT fk_po_warehouse
        FOREIGN KEY (warehouse_id)
        REFERENCES warehouses (warehouse_id)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,
    CONSTRAINT fk_po_supplier
        FOREIGN KEY (supplier_id)
        REFERENCES suppliers (supplier_id)
        ON UPDATE CASCADE
        ON DELETE RESTRICT
);

-- 6. Shipments
CREATE TABLE shipments (
    shipment_id VARCHAR(20) PRIMARY KEY,
    po_id VARCHAR(20) NOT NULL,
    staff_id VARCHAR(20) NOT NULL,
    vehicle_id VARCHAR(20) NOT NULL,
    dispatch_date DATE NOT NULL,
    arrival_date DATE NOT NULL,
    status VARCHAR(20) NOT NULL,
    shipment_attempt INTEGER NOT NULL CHECK (shipment_attempt >= 1),
    distance_km NUMERIC(8, 2) NOT NULL CHECK (distance_km >= 0),
    transit_duration_hrs INTEGER NOT NULL CHECK (transit_duration_hrs >= 0),
    CONSTRAINT fk_shipments_po
        FOREIGN KEY (po_id)
        REFERENCES purchase_orders (po_id)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,
    CONSTRAINT fk_shipments_staff
        FOREIGN KEY (staff_id)
        REFERENCES staff (staff_id)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,
    CONSTRAINT fk_shipments_vehicle
        FOREIGN KEY (vehicle_id)
        REFERENCES vehicles (vehicle_id)
        ON UPDATE CASCADE
        ON DELETE RESTRICT
);

-- Indexes on Foreign Keys for join & filter performance
CREATE INDEX idx_vehicles_depot_warehouse_id ON vehicles (depot_warehouse_id);
CREATE INDEX idx_po_warehouse_id ON purchase_orders (warehouse_id);
CREATE INDEX idx_po_supplier_id ON purchase_orders (supplier_id);
CREATE INDEX idx_shipments_po_id ON shipments (po_id);
CREATE INDEX idx_shipments_staff_id ON shipments (staff_id);
CREATE INDEX idx_shipments_vehicle_id ON shipments (vehicle_id);

select * from staff;

-- Sprint 3: Basic Analysis / Data Exploration
-- 1. What is the total number of warehouses?
SELECT COUNT(*) AS total_warehouses
FROM warehouses;
--2. What is the total number of purchase orders?
SELECT COUNT(*) AS total_purchase_orders
FROM purchase_orders;
--3. What is the total number of shipments?
SELECT COUNT(*) AS total_shipments
FROM shipments;
--4. What are the different product categories ordered?
SELECT DISTINCT product_category
FROM purchase_orders
ORDER BY product_category;
--5. How many staff members are currently active?
SELECT COUNT(*) AS active_staff
FROM staff
WHERE is_active = 'Yes';
--6. What are the different vehicle types in the fleet?
SELECT DISTINCT vehicle_type
FROM vehicles
ORDER BY vehicle_type;
--7. What is the total cost of all purchase orders?
SELECT ROUND(SUM(total_cost), 2) AS total_purchase_cost
FROM purchase_orders;
--8. What is the average quantity ordered per purchase order?
SELECT ROUND(AVG(quantity_ordered), 2) AS avg_quantity_per_order
FROM purchase_orders;

--Sprint 4: Objective-Based Analysis
-- Q1. Which warehouses generate the highest number of purchase orders?
SELECT
    w.warehouse_id,
    w.warehouse_name,
    COUNT(p.po_id) AS total_orders
FROM warehouses w
LEFT JOIN purchase_orders p
    ON w.warehouse_id = p.warehouse_id
GROUP BY w.warehouse_id, w.warehouse_name
ORDER BY total_orders DESC;

--Q2. Which suppliers receive the highest number of purchase orders?
SELECT
    s.supplier_id,
    s.supplier_name,
    COUNT(p.po_id) AS total_orders
FROM suppliers s
LEFT JOIN purchase_orders p
    ON s.supplier_id = p.supplier_id
GROUP BY s.supplier_id, s.supplier_name
ORDER BY total_orders DESC;

--Q3. Which supplier categories generate the highest order volume?
SELECT
    s.supplier_category,
    COUNT(p.po_id) AS total_orders
FROM suppliers s
LEFT JOIN purchase_orders p
    ON s.supplier_id = p.supplier_id
GROUP BY s.supplier_category
ORDER BY total_orders DESC;
--Q4. How are purchase orders distributed across different priorities?
SELECT
    order_priority,
    COUNT(*) AS total_orders,
    ROUND(
        COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 2
    ) AS order_percentage
FROM purchase_orders
GROUP BY order_priority
ORDER BY total_orders DESC;
--Q5. How does purchase order volume change monthly?
SELECT
    DATE_TRUNC('month', order_date)::DATE AS order_month,
    COUNT(*) AS total_orders
FROM purchase_orders
GROUP BY DATE_TRUNC('month', order_date)
ORDER BY order_month;
--Q6. Which product categories contribute the highest purchase order cost?
SELECT
    product_category,
    COUNT(*) AS total_orders,
    SUM(quantity_ordered) AS total_quantity,
    ROUND(SUM(total_cost), 2) AS total_cost
FROM purchase_orders
GROUP BY product_category
ORDER BY total_cost DESC;
--Q7. Which suppliers have the highest average purchase order value?
SELECT
    s.supplier_name,
    COUNT(p.po_id) AS total_orders,
    ROUND(AVG(p.total_cost), 2) AS avg_order_value,
    ROUND(SUM(p.total_cost), 2) AS total_purchase_value
FROM suppliers s
JOIN purchase_orders p
    ON s.supplier_id = p.supplier_id
GROUP BY s.supplier_id, s.supplier_name
ORDER BY avg_order_value DESC;
--4.2 Understand Warehouse Ordering Behaviour
--Q1. Which warehouses raise the highest number of purchase orders?
SELECT
    w.warehouse_name,
    COUNT(p.po_id) AS total_orders
FROM warehouses w
LEFT JOIN purchase_orders p
    ON w.warehouse_id = p.warehouse_id
GROUP BY w.warehouse_id, w.warehouse_name
ORDER BY total_orders DESC;
--Q2. Which warehouses have the highest total purchase expenditure?
SELECT
    w.warehouse_name,
    COUNT(p.po_id) AS total_orders,
    ROUND(COALESCE(SUM(p.total_cost), 0), 2) AS total_expenditure
FROM warehouses w
LEFT JOIN purchase_orders p
    ON w.warehouse_id = p.warehouse_id
GROUP BY w.warehouse_id, w.warehouse_name
ORDER BY total_expenditure DESC;
--Q3. Which regions generate the highest purchase order volume
SELECT
    w.region,
    COUNT(p.po_id) AS total_orders,
    ROUND(COALESCE(SUM(p.total_cost), 0), 2) AS total_cost
FROM warehouses w
LEFT JOIN purchase_orders p
    ON w.warehouse_id = p.warehouse_id
GROUP BY w.region
ORDER BY total_orders DESC;
--Q4. How does purchasing activity differ across warehouse types?
SELECT
    w.warehouse_type,
    COUNT(p.po_id) AS total_orders,
    ROUND(COALESCE(SUM(p.total_cost), 0), 2) AS total_cost,
    ROUND(AVG(p.total_cost), 2) AS avg_order_value
FROM warehouses w
LEFT JOIN purchase_orders p
    ON w.warehouse_id = p.warehouse_id
GROUP BY w.warehouse_type
ORDER BY total_orders DESC;
--Q5. How much does each warehouse spend monthly?
SELECT
    w.warehouse_name,
    DATE_TRUNC('month', p.order_date)::DATE AS order_month,
    COUNT(p.po_id) AS total_orders,
    ROUND(SUM(p.total_cost), 2) AS monthly_expenditure
FROM warehouses w
JOIN purchase_orders p
    ON w.warehouse_id = p.warehouse_id
GROUP BY
    w.warehouse_id,
    w.warehouse_name,
    DATE_TRUNC('month', p.order_date)
ORDER BY w.warehouse_name, order_month;
--Q6. Which warehouses have the highest average purchase order value?
SELECT
    w.warehouse_name,
    COUNT(p.po_id) AS total_orders,
    ROUND(AVG(p.total_cost), 2) AS avg_order_value
FROM warehouses w
JOIN purchase_orders p
    ON w.warehouse_id = p.warehouse_id
GROUP BY w.warehouse_id, w.warehouse_name
ORDER BY avg_order_value DESC;
--Q7. Which warehouses have the highest procurement spending per unit ordered?
SELECT
    w.warehouse_name,
    SUM(p.quantity_ordered) AS total_quantity,
    ROUND(SUM(p.total_cost), 2) AS total_cost,
    ROUND(
        SUM(p.total_cost) / NULLIF(SUM(p.quantity_ordered), 0),
        2
    ) AS cost_per_unit
FROM warehouses w
JOIN purchase_orders p
    ON w.warehouse_id = p.warehouse_id
GROUP BY w.warehouse_id, w.warehouse_name
ORDER BY cost_per_unit DESC;
--4.3 Evaluate Shipment Performance
--Q1. What is the distribution of shipments across different statuses?
SELECT
    status,
    COUNT(*) AS total_shipments,
    ROUND(
        COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (),
        2
    ) AS shipment_percentage
FROM shipments
GROUP BY status
ORDER BY total_shipments DESC;
--Q2. Which suppliers have the highest number of delivered shipments?
SELECT
    s.supplier_name,
    COUNT(sh.shipment_id) AS delivered_shipments
FROM suppliers s
JOIN purchase_orders p
    ON s.supplier_id = p.supplier_id
JOIN shipments sh
    ON p.po_id = sh.po_id
WHERE sh.status = 'Delivered'
GROUP BY s.supplier_id, s.supplier_name
ORDER BY delivered_shipments DESC;
--Q3. Which suppliers experience the most delayed shipments?
SELECT
    s.supplier_name,
    COUNT(sh.shipment_id) AS delayed_shipments
FROM suppliers s
JOIN purchase_orders p
    ON s.supplier_id = p.supplier_id
JOIN shipments sh
    ON p.po_id = sh.po_id
WHERE sh.status = 'Delayed'
GROUP BY s.supplier_id, s.supplier_name
ORDER BY delayed_shipments DESC;
--Q4. What is the average transit duration for each shipment status?
SELECT
    status,
    COUNT(*) AS total_shipments,
    ROUND(AVG(transit_duration_hrs), 2) AS avg_transit_hours
FROM shipments
GROUP BY status
ORDER BY avg_transit_hours DESC;
--Q5. Which warehouses have the highest shipment volume?
SELECT
    w.warehouse_name,
    COUNT(sh.shipment_id) AS total_shipments
FROM warehouses w
JOIN purchase_orders p
    ON w.warehouse_id = p.warehouse_id
JOIN shipments sh
    ON p.po_id = sh.po_id
GROUP BY w.warehouse_id, w.warehouse_name
ORDER BY total_shipments DESC;
--Q6. Which warehouses have the highest proportion of delayed shipments?
SELECT
    w.warehouse_name,
    COUNT(sh.shipment_id) AS total_shipments,
    COUNT(*) FILTER (
        WHERE sh.status = 'Delayed'
    ) AS delayed_shipments,
    ROUND(
        COUNT(*) FILTER (
            WHERE sh.status = 'Delayed'
        ) * 100.0 / NULLIF(COUNT(sh.shipment_id), 0),
        2
    ) AS delayed_percentage
FROM warehouses w
JOIN purchase_orders p
    ON w.warehouse_id = p.warehouse_id
JOIN shipments sh
    ON p.po_id = sh.po_id
GROUP BY w.warehouse_id, w.warehouse_name
ORDER BY delayed_percentage DESC;
--Q7. How does shipment performance change monthly?
SELECT
    DATE_TRUNC('month', dispatch_date)::DATE AS shipment_month,
    status,
    COUNT(*) AS total_shipments,
    ROUND(AVG(transit_duration_hrs), 2) AS avg_transit_hours
FROM shipments
GROUP BY
    DATE_TRUNC('month', dispatch_date),
    status
ORDER BY shipment_month, status;
--Q8. Which suppliers have the highest shipment damage rate?
SELECT
    s.supplier_name,
    COUNT(sh.shipment_id) AS total_shipments,
    COUNT(*) FILTER (
        WHERE sh.status = 'Damaged'
    ) AS damaged_shipments,
    ROUND(
        COUNT(*) FILTER (
            WHERE sh.status = 'Damaged'
        ) * 100.0 / NULLIF(COUNT(sh.shipment_id), 0),
        2
    ) AS damage_percentage
FROM suppliers s
JOIN purchase_orders p
    ON s.supplier_id = p.supplier_id
JOIN shipments sh
    ON p.po_id = sh.po_id
GROUP BY s.supplier_id, s.supplier_name
ORDER BY damage_percentage DESC;
--4.4 Understand Staff and Vehicle Performance
--Q1. Which staff members handle the highest number of shipments?
SELECT
    st.staff_id,
    st.staff_name,
    COUNT(sh.shipment_id) AS total_shipments
FROM staff st
LEFT JOIN shipments sh
    ON st.staff_id = sh.staff_id
GROUP BY st.staff_id, st.staff_name
ORDER BY total_shipments DESC;
--Q2. What are the shipment outcomes handled by each staff member?
SELECT
    st.staff_name,
    sh.status,
    COUNT(sh.shipment_id) AS total_shipments
FROM staff st
JOIN shipments sh
    ON st.staff_id = sh.staff_id
GROUP BY st.staff_id, st.staff_name, sh.status
ORDER BY st.staff_name, total_shipments DESC;
--Q3. Which staff members have the highest average transit duration?
SELECT
    st.staff_name,
    COUNT(sh.shipment_id) AS total_shipments,
    ROUND(AVG(sh.transit_duration_hrs), 2) AS avg_transit_hours
FROM staff st
JOIN shipments sh
    ON st.staff_id = sh.staff_id
GROUP BY st.staff_id, st.staff_name
ORDER BY avg_transit_hours DESC;
--Q4. Which staff members have the highest delivery success percentage?
SELECT
    st.staff_name,
    COUNT(sh.shipment_id) AS total_shipments,
    COUNT(*) FILTER (
        WHERE sh.status = 'Delivered'
    ) AS delivered_shipments,
    ROUND(
        COUNT(*) FILTER (
            WHERE sh.status = 'Delivered'
        ) * 100.0 / NULLIF(COUNT(sh.shipment_id), 0),
        2
    ) AS delivery_percentage
FROM staff st
JOIN shipments sh
    ON st.staff_id = sh.staff_id
GROUP BY st.staff_id, st.staff_name
ORDER BY delivery_percentage DESC;
--Q5. Which vehicle types are used most frequently?
SELECT
    v.vehicle_type,
    COUNT(sh.shipment_id) AS total_shipments
FROM vehicles v
LEFT JOIN shipments sh
    ON v.vehicle_id = sh.vehicle_id
GROUP BY v.vehicle_type
ORDER BY total_shipments DESC;
--Q6. Which vehicles have travelled the highest total distance?
SELECT
    v.vehicle_id,
    v.vehicle_type,
    SUM(sh.distance_km) AS total_distance_km,
    COUNT(sh.shipment_id) AS total_shipments
FROM vehicles v
JOIN shipments sh
    ON v.vehicle_id = sh.vehicle_id
GROUP BY v.vehicle_id, v.vehicle_type
ORDER BY total_distance_km DESC;
--Q7. Which vehicles have the highest average transit duration?
SELECT
    v.vehicle_id,
    v.vehicle_type,
    COUNT(sh.shipment_id) AS total_shipments,
    ROUND(AVG(sh.transit_duration_hrs), 2) AS avg_transit_hours
FROM vehicles v
JOIN shipments sh
    ON v.vehicle_id = sh.vehicle_id
GROUP BY v.vehicle_id, v.vehicle_type
ORDER BY avg_transit_hours DESC;
--Q8. Which vehicles have the highest delayed shipment percentage?
SELECT
    v.vehicle_id,
    v.vehicle_type,
    COUNT(sh.shipment_id) AS total_shipments,
    COUNT(*) FILTER (
        WHERE sh.status = 'Delayed'
    ) AS delayed_shipments,
    ROUND(
        COUNT(*) FILTER (
            WHERE sh.status = 'Delayed'
        ) * 100.0 / NULLIF(COUNT(sh.shipment_id), 0),
        2
    ) AS delayed_percentage
FROM vehicles v
JOIN shipments sh
    ON v.vehicle_id = sh.vehicle_id
GROUP BY v.vehicle_id, v.vehicle_type
ORDER BY delayed_percentage DESC;
--4.5 Identify Shipment Problems
--Q1. Which purchase orders required multiple shipment attempts?
SELECT
    po_id,
    COUNT(shipment_id) AS total_attempts
FROM shipments
GROUP BY po_id
HAVING COUNT(shipment_id) > 1
ORDER BY total_attempts DESC;
--Q2. Which purchase orders have the highest shipment attempt numbers?
SELECT
    po_id,
    MAX(shipment_attempt) AS max_attempt_number,
    COUNT(shipment_id) AS total_shipments
FROM shipments
GROUP BY po_id
HAVING MAX(shipment_attempt) > 1
ORDER BY max_attempt_number DESC;
--Q3. Which shipment statuses occur most frequently?
SELECT
    status,
    COUNT(*) AS total_shipments
FROM shipments
GROUP BY status
ORDER BY total_shipments DESC;
--Q4. Which purchase orders have experienced delayed or damaged shipments?
SELECT
    p.po_id,
    p.product_category,
    p.total_cost,
    COUNT(sh.shipment_id) AS total_shipments,
    COUNT(*) FILTER (
        WHERE sh.status IN ('Delayed', 'Damaged')
    ) AS problem_shipments
FROM purchase_orders p
JOIN shipments sh
    ON p.po_id = sh.po_id
GROUP BY p.po_id, p.product_category, p.total_cost
HAVING COUNT(*) FILTER (
    WHERE sh.status IN ('Delayed', 'Damaged')
) > 0
ORDER BY problem_shipments DESC;
--Q5. Which suppliers experience the highest shipment problems?
SELECT
    s.supplier_name,
    COUNT(sh.shipment_id) AS total_shipments,
    COUNT(*) FILTER (
        WHERE sh.status IN ('Delayed', 'Damaged')
    ) AS problem_shipments,
    ROUND(
        COUNT(*) FILTER (
            WHERE sh.status IN ('Delayed', 'Damaged')
        ) * 100.0 / NULLIF(COUNT(sh.shipment_id), 0),
        2
    ) AS problem_percentage
FROM suppliers s
JOIN purchase_orders p
    ON s.supplier_id = p.supplier_id
JOIN shipments sh
    ON p.po_id = sh.po_id
GROUP BY s.supplier_id, s.supplier_name
ORDER BY problem_percentage DESC;
--Q6. Which warehouses experience the highest shipment problems?
SELECT
    w.warehouse_name,
    COUNT(sh.shipment_id) AS total_shipments,
    COUNT(*) FILTER (
        WHERE sh.status IN ('Delayed', 'Damaged')
    ) AS problem_shipments,
    ROUND(
        COUNT(*) FILTER (
            WHERE sh.status IN ('Delayed', 'Damaged')
        ) * 100.0 / NULLIF(COUNT(sh.shipment_id), 0),
        2
    ) AS problem_percentage
FROM warehouses w
JOIN purchase_orders p
    ON w.warehouse_id = p.warehouse_id
JOIN shipments sh
    ON p.po_id = sh.po_id
GROUP BY w.warehouse_id, w.warehouse_name
ORDER BY problem_percentage DESC;
--Q7. Do purchase orders with multiple shipment attempts experience longer transit durations?
SELECT
    CASE
        WHEN attempt_count = 1 THEN 'Single Attempt'
        ELSE 'Multiple Attempts'
    END AS attempt_category,
    COUNT(*) AS total_purchase_orders,
    ROUND(AVG(total_transit_hours), 2) AS avg_transit_hours
FROM (
    SELECT
        po_id,
        COUNT(shipment_id) AS attempt_count,
        SUM(transit_duration_hrs) AS total_transit_hours
    FROM shipments
    GROUP BY po_id
) AS shipment_summary
GROUP BY attempt_category
ORDER BY avg_transit_hours DESC;
--Q8. Which purchase orders have no shipment records?
SELECT
    p.po_id,
    p.warehouse_id,
    p.supplier_id,
    p.order_date,
    p.total_cost
FROM purchase_orders p
LEFT JOIN shipments sh
    ON p.po_id = sh.po_id
WHERE sh.shipment_id IS NULL;
--Q9. Which suppliers have low reliability ratings and high shipment problem rates?
SELECT
    s.supplier_name,
    s.reliability_rating,
    COUNT(sh.shipment_id) AS total_shipments,
    COUNT(*) FILTER (
        WHERE sh.status IN ('Delayed', 'Damaged')
    ) AS problem_shipments,
    ROUND(
        COUNT(*) FILTER (
            WHERE sh.status IN ('Delayed', 'Damaged')
        ) * 100.0 / NULLIF(COUNT(sh.shipment_id), 0),
        2
    ) AS problem_percentage
FROM suppliers s
JOIN purchase_orders p
    ON s.supplier_id = p.supplier_id
JOIN shipments sh
    ON p.po_id = sh.po_id
GROUP BY
    s.supplier_id,
    s.supplier_name,
    s.reliability_rating
HAVING s.reliability_rating < 3
ORDER BY problem_percentage DESC;
--Q10. Which purchase orders were successfully delivered after multiple attempts?
SELECT
    po_id,
    MAX(shipment_attempt) AS attempts_required,
    COUNT(*) AS total_shipment_records
FROM shipments
GROUP BY po_id
HAVING MAX(shipment_attempt) > 1
   AND COUNT(*) FILTER (
       WHERE status = 'Delivered'
   ) > 0
ORDER BY attempts_required DESC;
--Q11. What percentage of purchase orders required multiple attempts?
WITH order_attempts AS (
    SELECT
        po_id,
        MAX(shipment_attempt) AS attempts
    FROM shipments
    GROUP BY po_id
)
SELECT
    COUNT(*) AS total_orders_with_shipments,
    COUNT(*) FILTER (
        WHERE attempts > 1
    ) AS multiple_attempt_orders,
    ROUND(
        COUNT(*) FILTER (
            WHERE attempts > 1
        ) * 100.0 / NULLIF(COUNT(*), 0),
        2
    ) AS multiple_attempt_percentage
FROM order_attempts;
--Q12. What is the average number of shipment attempts per purchase order?
SELECT
    ROUND(AVG(max_attempt), 2) AS avg_attempts_per_order
FROM (
    SELECT
        po_id,
        MAX(shipment_attempt) AS max_attempt
    FROM shipments
    GROUP BY po_id
) AS attempts;