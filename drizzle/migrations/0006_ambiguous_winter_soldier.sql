ALTER TABLE "products" ADD COLUMN "slug" varchar(150);
UPDATE "products" SET "slug" = lower(regexp_replace(trim(name), '[^a-zA-Z0-9]+', '-', 'g')) || '-' || id::text WHERE "slug" IS NULL;
ALTER TABLE "products" ALTER COLUMN "slug" SET NOT NULL;
--> statement-breakpoint
ALTER TABLE "products" ADD CONSTRAINT "products_slug_unique" UNIQUE("slug");
