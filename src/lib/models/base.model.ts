import { eq } from 'drizzle-orm';
import type { AnyPgColumn, PgTableWithColumns } from 'drizzle-orm/pg-core';
import { db } from '../../db';

export abstract class BaseModel<
  TTable extends PgTableWithColumns<any>,
  TSelect = any,
  TInsert = any
> {
  protected table: TTable;
  protected idColumn: AnyPgColumn;

  constructor(table: TTable, idColumn: AnyPgColumn) {
    this.table = table;
    this.idColumn = idColumn;
  }

  async findAll(): Promise<TSelect[]> {
    return db.select().from(this.table as any);
  }

  async findById(id: number): Promise<TSelect | null> {
    const [result] = await db
      .select()
      .from(this.table as any)
      .where(eq(this.idColumn, id))
      .limit(1);
    return result ?? null;
  }

  async create(data: TInsert): Promise<TSelect> {
    const [result] = await db.insert(this.table).values(data).returning();
    return result as TSelect;
  }

  async update(id: number, data: Partial<TInsert>): Promise<TSelect | null> {
    const [result] = await db
      .update(this.table as any)
      .set({ ...data, updatedAt: new Date() })
      .where(eq(this.idColumn, id))
      .returning();
    return result ?? null;
  }

  async delete(id: number): Promise<boolean> {
    const result = await db
      .delete(this.table)
      .where(eq(this.idColumn, id))
      .returning({ id: this.idColumn });
    return result.length > 0;
  }
}
