# KPI Dictionary

Per AGENTS.md §10, every metric must specify its formula, source, statuses,
timezone, dimensions, provisional/verified flag, rounding, and units.

## Live Bird Count
- **Formula:** `SUM(placements) + SUM(received transfers in) - SUM(received transfers out) - SUM(approved mortality)`
- **Source tables:** `batch_placements`, `batch_transfers` (status='received'), `mortality_records` (status='approved')
- **Statuses included:** Only approved mortality; only received transfers
- **Timezone:** N/A (derived from immutable records)
- **Dimensions:** Facility, Batch, Farm (via facility)
- **Verified:** Yes (all source records are immutable/approved)
- **Units:** Integer count of birds

## Hen-Day Egg Production (%)
- **Formula:** `(eggs collected on date / average live laying birds on date) × 100`
- **Average live laying birds:** `(opening live count + closing live count) / 2` where opening = count at start of farm-day, closing = count at end of farm-day (accounting for mortality/transfers during the day)
- **Source:** `egg_collection_lines` (quantity), bird reconciliation formula above
- **Timezone:** Farm timezone for farm-day boundaries
- **Dimensions:** Facility, Batch, Farm
- **Verified:** Only if all mortality for the day is approved
- **Rounding:** 1 decimal place
- **Units:** Percentage

## Eggs Collected (MTD)
- **Formula:** `SUM(egg_collection_lines.quantity)` for sessions in the month
- **Source:** `egg_collection_sessions`, `egg_collection_lines`
- **Date basis:** `collected_at` in farm timezone
- **Dimensions:** Facility, Batch, Grade, Farm
- **Verified:** Yes (collections are direct records)
- **Units:** Integer count of eggs

## Eggs Rejected
- **Formula:** `SUM(egg_rejections.quantity)`
- **Source:** `egg_rejections`
- **Dimensions:** Facility, Session
- **Units:** Integer count

## Egg Revenue (MTD)
- **Formula:** `SUM(egg_sale_lines.quantity × egg_sale_lines.unit_price)`
- **Source:** `egg_sales`, `egg_sale_lines`
- **Date basis:** `sold_at`
- **Dimensions:** Facility, Grade
- **Units:** Currency (₹), NUMERIC precision
- **Note:** Operational revenue only; GL posting deferred to Phase 5 integration

## Feed Cost (MTD)
- **Formula:** `SUM(feed_consumption.quantity × lot.unit_cost)` or `SUM(goods_receipt_lines.quantity × unit_cost)` depending on report
- **Source:** `feed_consumption`, `goods_receipt_lines`, `inventory_lots`
- **Dimensions:** Facility, Batch, Item
- **Units:** Currency (₹)

## Mortality Rate (%)
- **Formula:** `(approved mortality in period / average live birds in period) × 100`
- **Source:** `mortality_records` (status='approved'), bird reconciliation
- **Only approved:** Unapproved mortality is excluded
- **Rounding:** 2 decimal places
- **Units:** Percentage

## Net Margin (%)
- **Formula:** `((egg revenue - feed cost - medicine cost - operating expenses) / egg revenue) × 100`
- **Source:** Journal entries (posted), or operational tables pre-Phase-5
- **Verified:** Only when accounting entries are posted
- **Units:** Percentage
