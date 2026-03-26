WITH ranked AS (
  SELECT id, ROW_NUMBER() OVER (PARTITION BY name ORDER BY id) AS rn
  FROM products
)
UPDATE products AS p
SET name = p.name || '-' || p.id::text
FROM ranked AS r
WHERE p.id = r.id AND r.rn > 1;
--> statement-breakpoint
ALTER TABLE "products" ADD CONSTRAINT "products_name_unique" UNIQUE("name");
