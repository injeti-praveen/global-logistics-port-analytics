<div align="center">

# 🚢 Global Logistics and Port Operations Analytics

**From 10 messy Excel files to a validated SQL Server database and two sets of interactive dashboards**

![Python](https://img.shields.io/badge/Python-3776AB?style=for-the-badge&logo=python&logoColor=white)
![Pandas](https://img.shields.io/badge/Pandas-150458?style=for-the-badge&logo=pandas&logoColor=white)
![SQL Server](https://img.shields.io/badge/SQL_Server-CC2927?style=for-the-badge&logo=microsoftsqlserver&logoColor=white)
![Power BI](https://img.shields.io/badge/Power_BI-F2C811?style=for-the-badge&logo=powerbi&logoColor=black)
![Tableau](https://img.shields.io/badge/Tableau-E97627?style=for-the-badge&logo=tableau&logoColor=white)

</div>

---

## 📌 Overview

OceanLink Global Logistics ships cargo between **59 ports in 35 countries**. Its operational data was spread across ten separate files with duplicates, inconsistent labels, missing values and incomplete reference tables, so managers could not answer basic questions such as *how many shipments are late, which carriers perform worst, and where the cost comes from.*

This project cleans and standardises **20,000 shipments (Dec 2023 – Dec 2025)**, stores them in SQL Server, calculates **12 business KPIs** and delivers matching dashboards in **Power BI** and **Tableau**.

## 🎯 Objectives

1. Clean and standardise the raw data
2. Store it in a structured SQL Server database
3. Calculate the 12 agreed business KPIs
4. Build dashboards in Power BI and Tableau
5. Produce findings and recommendations for management

## 🔄 Pipeline

```
10 raw Excel files
      │  Python (pandas): clean_my_data.py
      ▼
10 clean CSV files
      │  SQL Server: import, validate, KPIs, 43 analysis queries, 8 views
      ▼
OceanLinkLogistics database
      ├──► Power BI  (6-page report)
      └──► Tableau   (5 dashboards)
```

Both tools read the **same SQL views**, so the numbers match everywhere (20,000 shipments, 36.62% on time, 63.38% late).

## 🗂️ Data

| Table | Rows | Description |
|---|---|---|
| Shipment_Details | 20,000 | Dates, customer, carrier, ports, weight, status |
| Customs_Clearance | 20,000 | Customs status, clearance date and fee |
| Delivery_Tracking | 60,000 | Three tracking events per shipment |
| Cost_Analysis | 20,000 | Transportation, warehouse, customs and total cost |
| Vessel_Schedule | 5,000 | Vessel voyages (140 vessels), dates and status |
| Port_Master | 59 | Ports and countries |
| Carrier_Master | 40 | Carriers and carrier types |
| Container_Master | 500 | Containers, types and capacity |
| Customer_Master | 552 | Customers and customer types |
| Warehouse_Master | 50 | Warehouses, locations and storage capacity |

## 🧹 Data Cleaning (Python)

| Issue found | Records | Action |
|---|---|---|
| Duplicate shipment rows | 47 | Removed (20,047 → 20,000) |
| Duplicate customs and cost records | 47 each | Removed, one record per shipment |
| Duplicate tracking events | 141 | Removed (60,141 → 60,000) |
| Impossible shipment dates (e.g. 32/01/2024) | 21 | Set to blank |
| Inconsistent status spelling | 64 | Standardised |
| Blank shipment status | 18 | 9 set to Delayed, 9 set to Unknown |
| Booked / In Transit with a delivery date | 25 | Relabelled Delayed |
| Delivered with no delivery date | 5 | Filled from tracking record |
| Missing shipment weight | 72 | Median fill, flagged in `Weight_Imputed` |
| Missing customs fee | 41 | Filled from matching cost record |
| Port codes missing from Port_Master | 19 | Added to the port table |
| Repeating Vessel_ID | 5,000 | Added a unique `Voyage_ID` |

## 🗄️ SQL Server

- **Validation:** row counts, missing values, date logic, status values; total cost = transportation + warehouse + customs on every row
- **Performance:** 8 indexes cut the main view from about **2 min 35 s to a few seconds**
- **Analysis:** 12 KPI queries and 43 short analysis queries
- **Views for dashboards:** `vw_Shipment_Performance`, `vw_Executive_KPIs`, `vw_Port_Operations`, `vw_Carrier_Performance`, `vw_Route_Performance`, `vw_Cost_Summary`, `vw_Warehouse_Performance`, `vw_Customs_Clearance`

## 📏 KPIs

| # | KPI | Result |
|---|---|---|
| 1 | Total shipments | 20,000 |
| 2 | On-time delivery % | 36.62% |
| 3 | Delay % | 63.38% |
| 4 | Average transit time | 21.14 days |
| 5 | Port congestion rate | 5.78% |
| 6 | Warehouse utilisation | About 3.4% (estimate) |
| 7 | Container utilisation | About 30.2% (estimate) |
| 8 | Carrier SLA compliance | 36.62% (31.8% to 42.2% by carrier) |
| 9 | Transport cost per shipment | 36,222.24 |
| 10 | Total logistics cost | 3,739,950,093 |
| 11 | Customs clearance time | 19.64 days |
| 12 | Delivery success rate | 68.34% |

## 📊 Dashboards

**Power BI (6 pages):** Executive Overview · Shipment Performance · Port Operations · Warehouse Performance · Carrier Performance · Cost Analysis

**Tableau (5 dashboards):** Executive Summary · Global Port Performance · Shipment Delay Analysis · Route Performance · Executive Recommendations

<!-- Add your screenshots to an /images folder, then these will display -->
![Power BI Executive Overview](images/powerbi_executive_overview.png)
![Power BI Shipment Performance](images/powerbi_shipment_performance.png)
![Power BI Port Operations](images/powerbi_port_operations.png)
![Tableau Executive Summary](images/tableau_executive_summary.png)
![Tableau Global Port Performance](images/tableau_global_port_performance.png)

## 🔍 Key Findings

1. **Reliability is the main weakness.** Only 36.62% of delivered shipments arrive on time, but none is more than 14 days late (average delay about 2 days).
2. **Customs is the biggest cost.** It is 76.5% of the 3.74 billion total cost, and 20.9% of customs records are held or rejected.
3. **Carriers differ.** On-time rates range from 31.8% (Wan Hai Lines) to 42.2% (K Line) across 40 carriers.
4. **Port delays are concentrated.** 5.78% of voyages are delayed overall, but Port of Savannah reaches 13.3% (Kaohsiung is lowest at 0.9%).
5. **Delay is system-wide,** not tied to one customer type or container type.
6. **Delay does not drive cost.** Late and on-time shipments cost about the same.

## ✅ Recommendations

| Priority | Recommendation | Why |
|---|---|---|
| High | Add a ~7-day buffer to promised delivery dates | Raises on-time delivery from 36.6% to about 90.7% |
| High | Reduce customs holds with complete documentation, pre-clearance and a customs broker | Customs is 76.5% of cost |
| High | Set SLA targets and penalties for carriers | On-time rates differ by more than 10 points |
| Medium | Add buffers or alternative ports for Savannah | 13.3% delayed voyages vs 0.9% at Kaohsiung |
| Medium | Investigate the highest-delay origin countries | Delay ranges from 57.1% to 68.1% |
| Medium | Negotiate volume-based rates with top cost countries | Three countries are about 27% of cost |
| Low | Plan capacity at the busiest ports | Tokyo, Savannah and Hamburg lead arrivals |

## ⚠️ Assumptions and Limitations

- Warehouse and container utilisation are **estimates** (no shipment-to-warehouse link; container capacity assumed in cubic metres)
- SLA compliance means delivered on or before the expected date (no separate SLA targets were provided)
- Port congestion is the share of delayed voyages (waiting time was not available)
- 19 ports were added from standard port codes and should be confirmed against the official list
- Route-level results use small samples (only 578 of 1,473 routes have 10+ delivered shipments)

## 📁 Repository Structure

```
global-logistics-port-analytics/
├── python/
│   └── clean_my_data.py
├── data/
│   └── clean_csv/                (10 cleaned CSV files)
├── sql/
│   ├── 01_validation.sql
│   ├── 02_kpi_queries.sql
│   ├── 03_views.sql
│   └── 04_easy_analytics_queries.sql
├── powerbi/
│   └── OceanLink_Dashboard.pbix
├── tableau/
│   └── (Tableau Public workbook link)
├── images/                       (dashboard screenshots)
├── Project_Report.pdf
└── README.md
```

## 🚀 How to Reproduce

1. Run `python/clean_my_data.py` on the raw Excel files to produce the clean CSVs
2. Create the `OceanLinkLogistics` database in SQL Server and import the CSVs
3. Run the SQL scripts in order: `01_validation` → `02_kpi_queries` → `03_views` → `04_easy_analytics_queries`
4. Open `OceanLink_Dashboard.pbix` in Power BI and point it to your SQL Server views

## 👤 Author

**Praveen Kumar Injeti** · [LinkedIn](https://www.linkedin.com/in/injeti-praveen-3731bb2b2) · [GitHub](https://github.com/injeti-praveen) · praveeninjeti927@gmail.com
