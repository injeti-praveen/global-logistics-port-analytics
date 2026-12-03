create database OceanLinkLogistics
use OceanLinkLogistics

select * from port_Master
select * from Carrier_Master
select * from Container_Master
select * from Customer_Master
select * from warehouse_master
select * from Vessel_Schedule
select * from Shipment_Details
select * from Customs_Clearance
select * from Delivery_Tracking
select * from Cost_Analysis

SELECT 'Shipment_Details' AS Table_Name, COUNT(*) AS Total_Rows FROM Shipment_Details UNION ALL
SELECT 'Customs_Clearance', COUNT(*) FROM Customs_Clearance UNION ALL
SELECT 'Delivery_Tracking', COUNT(*) FROM Delivery_Tracking UNION ALL
SELECT 'Cost_Analysis',     COUNT(*) FROM Cost_Analysis UNION ALL
SELECT 'Vessel_Schedule',   COUNT(*) FROM Vessel_Schedule UNION ALL
SELECT 'Port_Master',       COUNT(*) FROM Port_Master UNION ALL
SELECT 'Carrier_Master',    COUNT(*) FROM Carrier_Master UNION ALL
SELECT 'Container_Master',  COUNT(*) FROM Container_Master UNION ALL
SELECT 'Customer_Master',   COUNT(*) FROM Customer_Master UNION ALL
SELECT 'Warehouse_Master',  COUNT(*) FROM Warehouse_Master;

SELECT MIN(Shipment_Date) AS First_Shipment, MAX(Shipment_Date) AS Last_Shipment
FROM Shipment_Details;

SELECT TOP 10 s.Shipment_ID, c.Customer_Name, p.Port_Name AS Destination_Port, s.Shipment_Status
FROM Shipment_Details s
JOIN Customer_Master c ON c.Customer_ID = s.Customer_ID
JOIN Port_Master p ON p.Port_ID = s.Destination_Port_ID;


select * from Shipment_Details
where Shipment_Status = 'Delivered'

SELECT
  (SELECT COUNT(*) FROM Shipment_Details as s WHERE s.Shipment_ID NOT IN (SELECT Shipment_ID FROM Customs_Clearance))  AS No_Customs,
  (SELECT COUNT(*) FROM Shipment_Details as s WHERE s.Shipment_ID NOT IN (SELECT Shipment_ID FROM Cost_Analysis))      AS No_Cost,
  (SELECT COUNT(*) FROM Shipment_Details as s WHERE s.Shipment_ID NOT IN (SELECT Shipment_ID FROM Delivery_Tracking)) AS No_Tracking;


SELECT Shipment_Status, COUNT(*) AS Total
FROM Shipment_Details
GROUP BY Shipment_Status
ORDER BY Total DESC;

-- KPI 1: Total shipments
SELECT COUNT(*) AS Total_Shipments FROM Shipment_Details;

--KPI 2: On time delivery %
SELECT CAST(100.0 * SUM(CASE WHEN Actual_Delivery_Date <= Expected_Delivery_Date THEN 1 ELSE 0 END)
       / COUNT(*) AS DECIMAL(5,2)) AS On_Time_Delivery_Pct
FROM Shipment_Details
WHERE Actual_Delivery_Date IS NOT NULL;

--KPI 3: Delay %
SELECT CAST(100.0 * SUM(CASE WHEN Actual_Delivery_Date > Expected_Delivery_Date THEN 1 ELSE 0 END)
       / COUNT(*) AS DECIMAL(5,2)) AS Delay_Pct
FROM Shipment_Details
WHERE Actual_Delivery_Date IS NOT NULL;

--KPI 4: Average transit time (days)
SELECT CAST(AVG(1.0 * DATEDIFF(DAY, Shipment_Date, Actual_Delivery_Date)) AS DECIMAL(6,2)) AS Avg_Transit_Days
FROM Shipment_Details
WHERE Actual_Delivery_Date IS NOT NULL AND Shipment_Date IS NOT NULL;


--KPI 5:Port congestion rate (share of vessel voyages into each port that are delayed)
SELECT p.Port_Name, p.Country,
       COUNT(*) AS Voyages,
       SUM(CASE WHEN v.Vessel_Status = 'Delayed' THEN 1 ELSE 0 END) AS Delayed_Voyages,
       CAST(100.0 * SUM(CASE WHEN v.Vessel_Status = 'Delayed' THEN 1 ELSE 0 END) / COUNT(*) AS DECIMAL(5,2)) AS Congestion_Rate_Pct
FROM Vessel_Schedule v
JOIN Port_Master p ON p.Port_ID = v.Destination_Port_ID
GROUP BY p.Port_Name, p.Country
ORDER BY Congestion_Rate_Pct DESC;

--KPI 6: Warehouse utilization %
SELECT CAST(100.0 *
       (SELECT SUM(Shipment_Weight) / 1000.0 FROM Shipment_Details
        WHERE Actual_Delivery_Date IS NULL AND Shipment_Status <> 'Cancelled')
       / (SELECT SUM(Storage_Capacity) FROM Warehouse_Master) AS DECIMAL(6,2)) AS Warehouse_Utilization_Pct;


--KPI 7: Container utilization % (shipment tonnes divided by container capacity, capped at 100%)

SELECT c.Container_Type,
       COUNT(*) AS Shipments,
       CAST(AVG(100.0 * CASE WHEN s.Shipment_Weight / 1000.0 / c.Capacity > 1 THEN 1
                             ELSE s.Shipment_Weight / 1000.0 / c.Capacity END) AS DECIMAL(5,2)) AS Container_Utilization_Pct
FROM Shipment_Details s
JOIN Container_Master c ON c.Container_ID = s.Container_ID
GROUP BY c.Container_Type;

--KPI 8: Carrier SLA compliance % (delivered on or before the expected date)

SELECT ca.Carrier_Name,
       COUNT(*) AS Delivered_Shipments,
       CAST(100.0 * SUM(CASE WHEN s.Actual_Delivery_Date <= s.Expected_Delivery_Date THEN 1 ELSE 0 END)
            / COUNT(*) AS DECIMAL(5,2)) AS SLA_Compliance_Pct
FROM Shipment_Details s
JOIN Carrier_Master ca ON ca.Carrier_ID = s.Carrier_ID
WHERE s.Actual_Delivery_Date IS NOT NULL
GROUP BY ca.Carrier_Name
ORDER BY SLA_Compliance_Pct DESC;

--KPI 9: Transport cost per shipment

SELECT CAST(AVG(Transportation_Cost) AS DECIMAL(14,2)) AS Transport_Cost_Per_Shipment
FROM Cost_Analysis;


--KPI 10: Total logistics cost

SELECT CAST(SUM(Total_Logistics_Cost) AS DECIMAL(18,2)) AS Total_Logistics_Cost
FROM Cost_Analysis;

--KPI 11: Customs clearance time (days)

SELECT CAST(AVG(1.0 * DATEDIFF(DAY, s.Shipment_Date, cu.Clearance_Date)) AS DECIMAL(6,2)) AS Avg_Customs_Clearance_Days
FROM Customs_Clearance cu
JOIN Shipment_Details s ON s.Shipment_ID = cu.Shipment_ID
WHERE cu.Clearance_Status = 'Cleared' AND cu.Clearance_Date IS NOT NULL;

--KPI 12: Delivery success rate % (delivered shipments out of all non-cancelled shipments)

SELECT CAST(100.0 * COUNT(Actual_Delivery_Date)
       / SUM(CASE WHEN Shipment_Status <> 'Cancelled' THEN 1 ELSE 0 END) AS DECIMAL(5,2)) AS Delivery_Success_Rate_Pct
FROM Shipment_Details;

--ANALYTICS QUERIES
USE OceanLinkLogistics;
GO

-- 1.1 How many shipments are there?   (expect 20000)
SELECT COUNT(*) AS Total_Shipments
FROM Shipment_Details;

-- 1.2 Shipments by status
SELECT Shipment_Status, COUNT(*) AS Total
FROM Shipment_Details
GROUP BY Shipment_Status
ORDER BY Total DESC;

-- 1.3 On-time delivery %   (expect 36.62)
SELECT CAST(100.0 * SUM(Is_On_Time) / SUM(Is_Delivered) AS DECIMAL(5,2)) AS On_Time_Pct
FROM vw_Shipment_Performance;

-- 1.4 Delay %   (expect 63.38)
SELECT CAST(100.0 * SUM(Is_Late) / SUM(Is_Delivered) AS DECIMAL(5,2)) AS Delay_Pct
FROM vw_Shipment_Performance;

-- 1.5 Average transit time in days   (expect 21.14)
SELECT CAST(AVG(Transit_Days * 1.0) AS DECIMAL(5,2)) AS Avg_Transit_Days
FROM vw_Shipment_Performance;

-- 1.6 Shipments per month
SELECT Ship_Year_Month, COUNT(*) AS Shipments
FROM vw_Shipment_Performance
WHERE Ship_Year_Month IS NOT NULL
GROUP BY Ship_Year_Month
ORDER BY Ship_Year_Month;

-- 1.7 How many delivered shipments were on time (0 = no) and late (1 = yes)?
SELECT Is_Late, COUNT(*) AS Shipments
FROM vw_Shipment_Performance
WHERE Is_Delivered = 1
GROUP BY Is_Late;

-- 1.8 How many shipments were more than 7 days late?   (expect 1202)
SELECT COUNT(*) AS Late_More_Than_7_Days
FROM vw_Shipment_Performance
WHERE Delay_Days > 7;

-- 1.9 Delay % by origin country (top 10, countries with 100+ delivered shipments)
SELECT TOP 10 Origin_Country,
       CAST(100.0 * SUM(Is_Late) / SUM(Is_Delivered) AS DECIMAL(5,2)) AS Delay_Pct
FROM vw_Shipment_Performance
GROUP BY Origin_Country
HAVING SUM(Is_Delivered) >= 100
ORDER BY Delay_Pct DESC;

-- 1.10 Delay % by destination country (top 10)
SELECT TOP 10 Destination_Country,
       CAST(100.0 * SUM(Is_Late) / SUM(Is_Delivered) AS DECIMAL(5,2)) AS Delay_Pct
FROM vw_Shipment_Performance
GROUP BY Destination_Country
HAVING SUM(Is_Delivered) >= 100
ORDER BY Delay_Pct DESC;

-- 1.11 Worst 10 routes by delay % (routes with 30+ delivered shipments)
SELECT TOP 10 Route, Delay_Pct
FROM vw_Route_Performance
WHERE Delivered >= 30
ORDER BY Delay_Pct DESC;

-- 1.12 Best 10 routes (lowest delay %)
SELECT TOP 10 Route, Delay_Pct
FROM vw_Route_Performance
WHERE Delivered >= 30
ORDER BY Delay_Pct ASC;

-- 1.13 Average transit days by container type
SELECT Container_Type, CAST(AVG(Transit_Days * 1.0) AS DECIMAL(5,2)) AS Avg_Transit_Days
FROM vw_Shipment_Performance
GROUP BY Container_Type;

-- 1.14 Delay % by customer type
SELECT Customer_Type,
       CAST(100.0 * SUM(Is_Late) / SUM(Is_Delivered) AS DECIMAL(5,2)) AS Delay_Pct
FROM vw_Shipment_Performance
GROUP BY Customer_Type;

-- 1.15 Top 10 customers by number of shipments
SELECT TOP 10 Customer_Name, COUNT(*) AS Shipments
FROM vw_Shipment_Performance
GROUP BY Customer_Name
ORDER BY Shipments DESC;

-- 1.16 Shipments still open (not delivered and not cancelled)
SELECT COUNT(*) AS Open_Shipments
FROM vw_Shipment_Performance
WHERE Is_Delivered = 0 AND Shipment_Status <> 'Cancelled';


-- 2.1 Best 5 carriers (highest SLA compliance %)
SELECT TOP 5 Carrier_Name, SLA_Compliance_Pct
FROM vw_Carrier_Performance
ORDER BY SLA_Compliance_Pct DESC;

-- 2.2 Worst 5 carriers (lowest SLA compliance %)
SELECT TOP 5 Carrier_Name, SLA_Compliance_Pct
FROM vw_Carrier_Performance
ORDER BY SLA_Compliance_Pct ASC;

-- 2.3 Carriers with the highest delay % (top 10)
SELECT TOP 10 Carrier_Name,
       CAST(100.0 * SUM(Is_Late) / SUM(Is_Delivered) AS DECIMAL(5,2)) AS Delay_Pct
FROM vw_Shipment_Performance
GROUP BY Carrier_Name
ORDER BY Delay_Pct DESC;

-- 2.4 Does a higher price mean better service? (cost next to SLA %)
SELECT Carrier_Name, Avg_Transport_Cost, SLA_Compliance_Pct
FROM vw_Carrier_Performance
ORDER BY Avg_Transport_Cost DESC;

SELECT TOP 10 Port_Name, Inbound_Shipments
FROM vw_Port_Operations
ORDER BY Inbound_Shipments DESC;

-- 3.2 Ports with the most delayed vessels (top 10)
SELECT TOP 10 Port_Name, Delayed_Voyages
FROM vw_Port_Operations
ORDER BY Delayed_Voyages DESC;

-- 3.3 Port congestion rate % (delayed voyages / all voyages), top 10 with 30+ voyages
SELECT TOP 10 Port_Name, Port_Congestion_Rate_Pct
FROM vw_Port_Operations
WHERE Voyages >= 30
ORDER BY Port_Congestion_Rate_Pct DESC;

-- 3.4 Vessel voyages by status
SELECT Vessel_Status, COUNT(*) AS Voyages
FROM Vessel_Schedule
GROUP BY Vessel_Status;

-- 3.5 Average voyage length in days (finished voyages only)
SELECT CAST(AVG(DATEDIFF(DAY, Departure_Date, Arrival_Date) * 1.0) AS DECIMAL(5,2)) AS Avg_Voyage_Days
FROM Vessel_Schedule
WHERE Arrival_Date IS NOT NULL;

-- 3.6 Delayed voyages per month
SELECT YEAR(Departure_Date) AS Yr, MONTH(Departure_Date) AS Mon, COUNT(*) AS Delayed_Voyages
FROM Vessel_Schedule
WHERE Vessel_Status = 'Delayed'
GROUP BY YEAR(Departure_Date), MONTH(Departure_Date)
ORDER BY Yr, Mon;


-- 4.1 Total cost by type
SELECT SUM(Transportation_Cost) AS Transport,
       SUM(Warehouse_Cost)      AS Warehouse,
       SUM(Customs_Cost)        AS Customs,
       SUM(Total_Logistics_Cost) AS Total
FROM Cost_Analysis;

-- 4.2 Share of each cost type in %   (customs is about 76%)
SELECT CAST(100.0 * SUM(Transportation_Cost) / SUM(Total_Logistics_Cost) AS DECIMAL(5,2)) AS Transport_Pct,
       CAST(100.0 * SUM(Warehouse_Cost)      / SUM(Total_Logistics_Cost) AS DECIMAL(5,2)) AS Warehouse_Pct,
       CAST(100.0 * SUM(Customs_Cost)        / SUM(Total_Logistics_Cost) AS DECIMAL(5,2)) AS Customs_Pct
FROM Cost_Analysis;

-- 4.3 Total cost per month
SELECT Ship_Year_Month, SUM(Total_Logistics_Cost) AS Total_Cost
FROM vw_Shipment_Performance
WHERE Ship_Year_Month IS NOT NULL
GROUP BY Ship_Year_Month
ORDER BY Ship_Year_Month;

-- 4.4 Top 10 destination countries by cost   (expect China, United States, Japan first)
SELECT TOP 10 Destination_Country, SUM(Total_Logistics_Cost) AS Total_Cost
FROM vw_Shipment_Performance
GROUP BY Destination_Country
ORDER BY Total_Cost DESC;

-- 4.5 Top 10 carriers by total cost
SELECT TOP 10 Carrier_Name, Total_Logistics_Cost
FROM vw_Carrier_Performance
ORDER BY Total_Logistics_Cost DESC;

-- 4.6 Most expensive 10 routes (average cost per shipment, 30+ shipments)
SELECT TOP 10 Route, Avg_Cost_Per_Shipment
FROM vw_Route_Performance
WHERE Shipments >= 30
ORDER BY Avg_Cost_Per_Shipment DESC;

-- 4.7 Do late shipments cost more? (0 = on time, 1 = late)
SELECT Is_Late, CAST(AVG(Total_Logistics_Cost) AS DECIMAL(14,2)) AS Avg_Cost
FROM vw_Shipment_Performance
WHERE Is_Delivered = 1
GROUP BY Is_Late;



-- 5.1 Customs records by status   (Cleared, Pending, Held, Rejected)
SELECT Clearance_Status, COUNT(*) AS Records
FROM Customs_Clearance
GROUP BY Clearance_Status;

-- 5.2 Total customs fees
SELECT SUM(Customs_Fee) AS Total_Customs_Fees
FROM Customs_Clearance;

-- 5.3 Average days to clear customs
SELECT CAST(AVG(Customs_Clearance_Days * 1.0) AS DECIMAL(5,2)) AS Avg_Clearance_Days
FROM vw_Shipment_Performance
WHERE Clearance_Status = 'Cleared';

-- 5.4 Slowest 10 countries for customs clearance (50+ cleared shipments)
SELECT TOP 10 Destination_Country,
       CAST(AVG(Customs_Clearance_Days * 1.0) AS DECIMAL(5,2)) AS Avg_Clearance_Days
FROM vw_Shipment_Performance
WHERE Clearance_Status = 'Cleared'
GROUP BY Destination_Country
HAVING COUNT(*) >= 50
ORDER BY Avg_Clearance_Days DESC;

-- 5.5 Countries with the most held shipments (top 10)
SELECT TOP 10 Destination_Country, COUNT(*) AS Held_Shipments
FROM vw_Shipment_Performance
WHERE Clearance_Status = 'Held'
GROUP BY Destination_Country
ORDER BY Held_Shipments DESC;


-- 6.1 Total warehouse capacity
SELECT SUM(Storage_Capacity) AS Total_Capacity
FROM Warehouse_Master;

-- 6.2 Warehouses and capacity by type
SELECT Warehouse_Type, COUNT(*) AS Warehouses, SUM(Storage_Capacity) AS Capacity
FROM Warehouse_Master
GROUP BY Warehouse_Type;

-- 6.3 Biggest 10 warehouses
SELECT TOP 10 Warehouse_Name, Warehouse_Location, Storage_Capacity
FROM Warehouse_Master
ORDER BY Storage_Capacity DESC;

-- 6.4 Containers by status
SELECT Container_Status, COUNT(*) AS Containers
FROM Container_Master
GROUP BY Container_Status;

-- 6.5 Container utilization % by type (shipment tonnes / container capacity)
SELECT Container_Type,
       CAST(100.0 * AVG(Container_Utilization) AS DECIMAL(5,2)) AS Utilization_Pct
FROM vw_Shipment_Performance
GROUP BY Container_Type;
GO


--VIEWS

USE OceanLinkLogistics;
GO

/* 1. Shipment-level fact view: one row per shipment, everything joined once */
CREATE OR ALTER VIEW dbo.vw_Shipment_Performance AS
SELECT
    s.Shipment_ID, s.Shipment_Date,
    YEAR(s.Shipment_Date) AS Ship_Year, MONTH(s.Shipment_Date) AS Ship_Month_No,
    FORMAT(s.Shipment_Date,'yyyy-MM') AS Ship_Year_Month,
    s.Shipment_Status, s.Expected_Delivery_Date, s.Actual_Delivery_Date,
    cu.Customer_Name, cu.Customer_Type, cu.Customer_Status,
    ca.Carrier_Name, ca.Carrier_Type,
    o.Port_ID AS Origin_Port_ID, o.Port_Name AS Origin_Port, o.Country AS Origin_Country,
    d.Port_ID AS Destination_Port_ID, d.Port_Name AS Destination_Port, d.Country AS Destination_Country,
    o.Port_Name + ' -> ' + d.Port_Name AS Route,
    ct.Container_Type, ct.Capacity AS Container_Capacity,
    s.Shipment_Weight,
    CASE WHEN s.Shipment_Weight IS NULL THEN NULL
         WHEN s.Shipment_Weight/1000.0/ct.Capacity > 1 THEN 1.0
         ELSE s.Shipment_Weight/1000.0/ct.Capacity END AS Container_Utilization,
    -- delivery measures
    CASE WHEN s.Actual_Delivery_Date IS NOT NULL THEN 1 ELSE 0 END AS Is_Delivered,
    CASE WHEN s.Actual_Delivery_Date <= s.Expected_Delivery_Date THEN 1 ELSE 0 END AS Is_On_Time,
    CASE WHEN s.Actual_Delivery_Date >  s.Expected_Delivery_Date THEN 1 ELSE 0 END AS Is_Late,
    DATEDIFF(DAY, s.Shipment_Date, s.Actual_Delivery_Date)           AS Transit_Days,
    DATEDIFF(DAY, s.Expected_Delivery_Date, s.Actual_Delivery_Date)  AS Delay_Days,
    -- customs
    cc.Clearance_Status, cc.Clearance_Date, cc.Customs_Fee,
    DATEDIFF(DAY, s.Shipment_Date, cc.Clearance_Date) AS Customs_Clearance_Days,
    -- costs
    co.Transportation_Cost, co.Warehouse_Cost, co.Customs_Cost, co.Total_Logistics_Cost
FROM dbo.Shipment_Details s
LEFT JOIN dbo.Customer_Master   cu ON cu.Customer_ID  = s.Customer_ID
LEFT JOIN dbo.Carrier_Master    ca ON ca.Carrier_ID   = s.Carrier_ID
LEFT JOIN dbo.Port_Master       o  ON o.Port_ID       = s.Origin_Port_ID
LEFT JOIN dbo.Port_Master       d  ON d.Port_ID       = s.Destination_Port_ID
LEFT JOIN dbo.Container_Master  ct ON ct.Container_ID = s.Container_ID
LEFT JOIN dbo.Customs_Clearance cc ON cc.Shipment_ID  = s.Shipment_ID
LEFT JOIN dbo.Cost_Analysis     co ON co.Shipment_ID  = s.Shipment_ID;
GO

/* 2. Executive KPI card: a single row */
CREATE OR ALTER VIEW dbo.vw_Executive_KPIs AS
SELECT
    COUNT(*)                                                                             AS Total_Shipments,
    CAST(100.0 * SUM(Is_On_Time) / NULLIF(SUM(Is_Delivered),0) AS DECIMAL(5,2))          AS On_Time_Delivery_Pct,
    CAST(100.0 * SUM(Is_Late)    / NULLIF(SUM(Is_Delivered),0) AS DECIMAL(5,2))          AS Shipment_Delay_Pct,
    CAST(AVG(1.0 * Transit_Days) AS DECIMAL(6,2))                                        AS Avg_Transit_Days,
    CAST(100.0 * SUM(Is_Delivered) / NULLIF(SUM(CASE WHEN Shipment_Status <> 'Cancelled' THEN 1 END),0) AS DECIMAL(5,2)) AS Delivery_Success_Rate_Pct,
    CAST(AVG(Transportation_Cost) AS DECIMAL(14,2))                                      AS Transport_Cost_Per_Shipment,
    CAST(SUM(Total_Logistics_Cost) AS DECIMAL(18,2))                                     AS Total_Logistics_Cost,
    CAST(AVG(CASE WHEN Clearance_Status = 'Cleared' THEN 1.0 * Customs_Clearance_Days END) AS DECIMAL(6,2)) AS Avg_Customs_Clearance_Days,
    CAST(100.0 * AVG(Container_Utilization) AS DECIMAL(5,2))                             AS Container_Utilization_Pct
FROM dbo.vw_Shipment_Performance;
GO

/* 3. Port operations: shipments handled + vessel congestion, one row per port */
CREATE OR ALTER VIEW dbo.vw_Port_Operations AS
WITH outb AS (
    SELECT Origin_Port_ID AS Port_ID, COUNT(*) AS Outbound_Shipments FROM dbo.Shipment_Details GROUP BY Origin_Port_ID
), inb AS (
    SELECT Destination_Port_ID AS Port_ID, COUNT(*) AS Inbound_Shipments,
           SUM(CASE WHEN Actual_Delivery_Date > Expected_Delivery_Date THEN 1 ELSE 0 END) AS Late_Inbound,
           COUNT(Actual_Delivery_Date) AS Delivered_Inbound,
           AVG(1.0 * DATEDIFF(DAY, Expected_Delivery_Date, Actual_Delivery_Date)) AS Avg_Delay_Days
    FROM dbo.Shipment_Details GROUP BY Destination_Port_ID
), vsl AS (
    SELECT Destination_Port_ID AS Port_ID, COUNT(*) AS Voyages,
           SUM(CASE WHEN Vessel_Status = 'Delayed'   THEN 1 ELSE 0 END) AS Delayed_Voyages,
           SUM(CASE WHEN Vessel_Status = 'Cancelled' THEN 1 ELSE 0 END) AS Cancelled_Voyages
    FROM dbo.Vessel_Schedule GROUP BY Destination_Port_ID
)
SELECT p.Port_ID, p.Port_Name, p.Country, p.Port_Type, p.Port_Status,
       ISNULL(outb.Outbound_Shipments,0) AS Outbound_Shipments,
       ISNULL(inb.Inbound_Shipments,0)   AS Inbound_Shipments,
       CAST(100.0 * inb.Late_Inbound / NULLIF(inb.Delivered_Inbound,0) AS DECIMAL(5,2)) AS Inbound_Delay_Pct,
       CAST(inb.Avg_Delay_Days AS DECIMAL(6,2)) AS Avg_Inbound_Delay_Days,
       ISNULL(vsl.Voyages,0) AS Voyages, ISNULL(vsl.Delayed_Voyages,0) AS Delayed_Voyages,
       ISNULL(vsl.Cancelled_Voyages,0) AS Cancelled_Voyages,
       CAST(100.0 * vsl.Delayed_Voyages / NULLIF(vsl.Voyages,0) AS DECIMAL(5,2)) AS Port_Congestion_Rate_Pct
FROM dbo.Port_Master p
LEFT JOIN outb ON outb.Port_ID = p.Port_ID
LEFT JOIN inb  ON inb.Port_ID  = p.Port_ID
LEFT JOIN vsl  ON vsl.Port_ID  = p.Port_ID;
GO

/* 4. Carrier performance */
CREATE OR ALTER VIEW dbo.vw_Carrier_Performance AS
SELECT Carrier_Name, Carrier_Type,
       COUNT(*)                      AS Shipments,
       SUM(Is_Delivered)             AS Delivered,
       CAST(100.0 * SUM(Is_On_Time) / NULLIF(SUM(Is_Delivered),0) AS DECIMAL(5,2)) AS SLA_Compliance_Pct,
       CAST(AVG(1.0 * Delay_Days) AS DECIMAL(6,2))   AS Avg_Delay_Days,
       CAST(AVG(1.0 * Transit_Days) AS DECIMAL(6,2)) AS Avg_Transit_Days,
       CAST(AVG(Transportation_Cost) AS DECIMAL(14,2)) AS Avg_Transport_Cost,
       CAST(SUM(Total_Logistics_Cost) AS DECIMAL(18,2)) AS Total_Logistics_Cost
FROM dbo.vw_Shipment_Performance
GROUP BY Carrier_Name, Carrier_Type;
GO

/* 5. Route performance (for the Tableau route analysis) */
CREATE OR ALTER VIEW dbo.vw_Route_Performance AS
SELECT Origin_Port, Origin_Country, Destination_Port, Destination_Country, Route,
       COUNT(*) AS Shipments, SUM(Is_Delivered) AS Delivered,
       CAST(100.0 * SUM(Is_Late) / NULLIF(SUM(Is_Delivered),0) AS DECIMAL(5,2)) AS Delay_Pct,
       CAST(AVG(1.0 * Transit_Days) AS DECIMAL(6,2)) AS Avg_Transit_Days,
       CAST(AVG(Total_Logistics_Cost) AS DECIMAL(14,2)) AS Avg_Cost_Per_Shipment
FROM dbo.vw_Shipment_Performance
GROUP BY Origin_Port, Origin_Country, Destination_Port, Destination_Country, Route;
GO

/* 6. Cost summary by month, country and cost component */
CREATE OR ALTER VIEW dbo.vw_Cost_Summary AS
SELECT Ship_Year_Month, Ship_Year, Destination_Country, Carrier_Name,
       COUNT(*) AS Shipments,
       CAST(SUM(Transportation_Cost) AS DECIMAL(18,2)) AS Transportation_Cost,
       CAST(SUM(Warehouse_Cost)      AS DECIMAL(18,2)) AS Warehouse_Cost,
       CAST(SUM(Customs_Cost)        AS DECIMAL(18,2)) AS Customs_Cost,
       CAST(SUM(Total_Logistics_Cost) AS DECIMAL(18,2)) AS Total_Logistics_Cost
FROM dbo.vw_Shipment_Performance
GROUP BY Ship_Year_Month, Ship_Year, Destination_Country, Carrier_Name;
GO

/* 7. Warehouse performance (country-level utilization PROXY - see note in 02_kpi_queries.sql) */
CREATE OR ALTER VIEW dbo.vw_Warehouse_Performance AS
WITH wh AS (
    SELECT Warehouse_ID, Warehouse_Name, Warehouse_Type, Storage_Capacity, Warehouse_Location,
           CASE LTRIM(RIGHT(Warehouse_Location, CHARINDEX(',', REVERSE(Warehouse_Location)) - 1))
                WHEN 'UAE' THEN 'United Arab Emirates' WHEN 'USA' THEN 'United States'
                WHEN 'UK' THEN 'United Kingdom'        WHEN 'Hong Kong' THEN 'Hong Kong SAR'
                ELSE LTRIM(RIGHT(Warehouse_Location, CHARINDEX(',', REVERSE(Warehouse_Location)) - 1)) END AS Country
    FROM dbo.Warehouse_Master
), cap AS (
    SELECT Country, SUM(Storage_Capacity) AS Country_Capacity FROM wh GROUP BY Country
), pipeline AS (
    SELECT Destination_Country AS Country, SUM(Shipment_Weight)/1000.0 AS Pipeline_Tonnes
    FROM dbo.vw_Shipment_Performance
    WHERE Is_Delivered = 0 AND Shipment_Status <> 'Cancelled'
    GROUP BY Destination_Country
)
SELECT wh.Warehouse_ID, wh.Warehouse_Name, wh.Warehouse_Type, wh.Warehouse_Location, wh.Country,
       wh.Storage_Capacity, cap.Country_Capacity,
       CAST(ISNULL(pl.Pipeline_Tonnes,0) AS DECIMAL(12,1)) AS Country_Pipeline_Tonnes,
       CAST(100.0 * ISNULL(pl.Pipeline_Tonnes,0) / cap.Country_Capacity AS DECIMAL(6,2)) AS Utilization_Pct_Proxy
FROM wh
JOIN cap ON cap.Country = wh.Country
LEFT JOIN pipeline pl ON pl.Country = wh.Country;
GO

/* 8. Customs clearance */
CREATE OR ALTER VIEW dbo.vw_Customs_Clearance AS
SELECT Ship_Year_Month, Destination_Country, Clearance_Status,
       COUNT(*) AS Records,
       CAST(SUM(Customs_Fee) AS DECIMAL(18,2)) AS Total_Fees,
       CAST(AVG(CASE WHEN Clearance_Status = 'Cleared' THEN 1.0 *  Customs_Clearance_Days END) AS DECIMAL(6,2)) AS Avg_Clearance_Days
FROM dbo.vw_Shipment_Performance
GROUP BY Ship_Year_Month, Destination_Country, Clearance_Status;
GO

-- Quick smoke test
SELECT * FROM dbo.vw_Executive_KPIs;
GO


IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_Customs_Ship' AND object_id = OBJECT_ID('dbo.Customs_Clearance'))
    CREATE INDEX IX_Customs_Ship ON dbo.Customs_Clearance (Shipment_ID);

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_Cost_Ship' AND object_id = OBJECT_ID('dbo.Cost_Analysis'))
    CREATE INDEX IX_Cost_Ship ON dbo.Cost_Analysis (Shipment_ID);

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_Track_Ship' AND object_id = OBJECT_ID('dbo.Delivery_Tracking'))
    CREATE INDEX IX_Track_Ship ON dbo.Delivery_Tracking (Shipment_ID);

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_Ship_Cust' AND object_id = OBJECT_ID('dbo.Shipment_Details'))
    CREATE INDEX IX_Ship_Cust ON dbo.Shipment_Details (Customer_ID);

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_Ship_Carrier' AND object_id = OBJECT_ID('dbo.Shipment_Details'))
    CREATE INDEX IX_Ship_Carrier ON dbo.Shipment_Details (Carrier_ID);

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_Ship_Origin' AND object_id = OBJECT_ID('dbo.Shipment_Details'))
    CREATE INDEX IX_Ship_Origin ON dbo.Shipment_Details (Origin_Port_ID);

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_Ship_Dest' AND object_id = OBJECT_ID('dbo.Shipment_Details'))
    CREATE INDEX IX_Ship_Dest ON dbo.Shipment_Details (Destination_Port_ID);

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_Ship_Cont' AND object_id = OBJECT_ID('dbo.Shipment_Details'))
    CREATE INDEX IX_Ship_Cont ON dbo.Shipment_Details (Container_ID);

SELECT OBJECT_NAME(object_id) AS Table_Name, name AS Index_Name
FROM sys.indexes
WHERE name LIKE 'IX[_]%'
ORDER BY Table_Name, Index_Name;

SELECT * FROM dbo.vw_Executive_KPIs;

CREATE OR ALTER VIEW dbo.vw_Warehouse_Performance AS
WITH wh AS (
    SELECT Warehouse_ID, Warehouse_Name, Warehouse_Type, Storage_Capacity, Warehouse_Location,
           CASE LTRIM(RIGHT(Warehouse_Location, CHARINDEX(',', REVERSE(Warehouse_Location) + ',') - 1))
                WHEN 'UAE' THEN 'United Arab Emirates' WHEN 'USA' THEN 'United States'
                WHEN 'UK' THEN 'United Kingdom'        WHEN 'Hong Kong' THEN 'Hong Kong SAR'
                ELSE LTRIM(RIGHT(Warehouse_Location, CHARINDEX(',', REVERSE(Warehouse_Location) + ',') - 1)) END AS Country
    FROM dbo.Warehouse_Master
), cap AS (
    SELECT Country, SUM(Storage_Capacity) AS Country_Capacity FROM wh GROUP BY Country
), pipeline AS (
    SELECT Destination_Country AS Country, SUM(Shipment_Weight)/1000.0 AS Pipeline_Tonnes
    FROM dbo.vw_Shipment_Performance
    WHERE Is_Delivered = 0 AND Shipment_Status <> 'Cancelled'
    GROUP BY Destination_Country
)
SELECT wh.Warehouse_ID, wh.Warehouse_Name, wh.Warehouse_Type, wh.Warehouse_Location, wh.Country,
       wh.Storage_Capacity, cap.Country_Capacity,
       CAST(ISNULL(pl.Pipeline_Tonnes,0) AS DECIMAL(12,1)) AS Country_Pipeline_Tonnes,
       CAST(100.0 * ISNULL(pl.Pipeline_Tonnes,0) / cap.Country_Capacity AS DECIMAL(6,2)) AS Utilization_Pct_Proxy
FROM wh
JOIN cap ON cap.Country = wh.Country
LEFT JOIN pipeline pl ON pl.Country = wh.Country;


SELECT * FROM dbo.vw_Warehouse_Performance;


SELECT * FROM dbo.vw_Executive_KPIs;

























