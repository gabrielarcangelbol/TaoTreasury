-- ============================================================================
-- Seed: product catalog, taken from IDC-25122026.xlsx (sheet ProductCosts).
-- Run AFTER supabase_migration_expenses_products.sql.
-- Safe to run twice (existing names are skipped).
--
-- opening_units / opening_invested_usd = purchases made BEFORE the app, with
-- the landed cost from your sheet (item + shipping + fees + shipping to Venezuela).
-- Retail prices are the ones in your sheet. Check them: for example the
-- 10,000 mAh powerbank sells at $35 in the app but $40 in the sheet.
-- You can edit any of this later from Products -> pencil icon.
-- ============================================================================

insert into products
    (name, variants, code, supplier, retail_price_usd, opening_units, opening_invested_usd, notes)
values
    ('Callera',
     array['Negra', 'Rosada', 'Azul', 'Verde', 'Gris'],
     null, 'Huizhou Jinke Rubber Co., Ltd.', 6.00, 110, 105.86,
     'JinKe silicone weight-lifting grips. History = first lot of 110 units. The 1000-unit order of Oct 2026 should be loaded as a Supplier payment expense linked to this product.'),

    ('Powerbank 10000 mAh',
     array[]::text[],
     null, 'Shenzhen Lisen Technology Co., Ltd.', 40.00, 48, 736.57,
     'LISEN 27W portable magnetic wireless charger 10000mAh.'),

    ('Powerbank 5000 mAh',
     array[]::text[],
     null, 'Shenzhen Lisen Technology Co., Ltd.', 30.00, 72, 906.23,
     'LISEN Ultra Thin Qi2 15W magnetic power bank 5000mAh.'),

    ('Hand grip strengthener',
     array['Digital - Black', 'Digital - Blue', 'Digital - Black Blue', 'Analog - Black Blue'],
     null, 'Suzhou Industrial Park Tongtai Trading Firm', 15.00, 6, 47.96,
     null),

    ('Wrist strength ball',
     array['Black', 'Blue'],
     null, 'Shijiazhuang Aofeite Imp & Exp Co., Ltd.', 25.00, 2, 42.06,
     null),

    ('Metal Gyro Ball',
     array['Red (with case)', 'Black', 'Blue'],
     null, 'Shijiazhuang Maikesi Brace Technology Co., Ltd.', 30.00, 3, 45.12,
     'Custom Metal Gyro Ball wrist muscle recovery.'),

    ('Lentes Blue Light',
     array['Blue Hack Rojos', 'Blue Hack Amarillos', 'Blue Blockers'],
     'SR5109-WD-7', 'Hong Kong Sunray Group Co., Limited', 35.00, 16, 246.69,
     'Two lots: 10 units at $11.55 each and 6 units at $21.86 each (cost per unit shows the weighted average). Retail $20 in the first lot, $35 in the second: check which one applies.')
on conflict (name) do nothing;

-- ----------------------------------------------------------------------------
-- NOT loaded on purpose. They need a decision from you (same product as another
-- one? still sold?). Uncomment and edit the ones you want.
-- ----------------------------------------------------------------------------
-- ('Workout grip (anti-slip)', array[]::text[], null, 'Hebei Chongfeng', 10.00, 14, 125.70, 'Same product as Callera, or a different one?'),
-- ('Grip socks', array[]::text[], null, 'several suppliers', 15.00, 0, 0, 'Several models and suppliers in ProductCosts: define which ones to track.'),
-- ('TELESIN Pro Shot grip', array[]::text[], null, 'Shenzhen Select Hi', 90.00, 1, 61.30, 'Two rows in ProductCosts ($61.30 and $22.87).'),
-- ('Phone case with smart screen', array['A2', 'X16', 'P5'], null, 'Shenzhen Qurun Tec', 70.00, 5, 108.57, 'A2 $29.81, X16 $38.51, P5 (3 units) $40.25.'),
-- ('600W Quick PD Charger 8-port', array[]::text[], null, 'Guangzhou Luxun Te', 80.00, 1, 49.48, null),
-- ('Overgrips and grip tape', array[]::text[], null, 'several suppliers', 3.00, 0, 0, 'Samples and low-cost lots; probably one product with variants.');

-- Sanity check: units, invested and cost per unit for what was just loaded.
select name,
       opening_units,
       opening_invested_usd,
       round(opening_invested_usd / nullif(opening_units, 0), 2) as cost_per_unit,
       retail_price_usd
from products
order by name;
