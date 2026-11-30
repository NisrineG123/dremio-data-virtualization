DROP TABLE IF EXISTS raw_order_items, raw_products, raw_category_translation;

CREATE TABLE raw_order_items (
  order_id text, order_item_id text, product_id text, seller_id text,
  shipping_limit_date text, price text, freight_value text
);

CREATE TABLE raw_products (
  product_id text, product_category_name text, product_name_lenght text,
  product_description_lenght text, product_photos_qty text, product_weight_g text,
  product_length_cm text, product_height_cm text, product_width_cm text
);

CREATE TABLE raw_category_translation (
  product_category_name text, product_category_name_english text
);

\copy raw_order_items FROM '/tmp/order_items.csv' WITH (FORMAT csv, HEADER true)
\copy raw_products FROM '/tmp/products.csv' WITH (FORMAT csv, HEADER true)
\copy raw_category_translation FROM '/tmp/translation.csv' WITH (FORMAT csv, HEADER true)
