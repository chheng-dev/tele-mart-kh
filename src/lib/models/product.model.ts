import { db } from '@/db';
import { products } from '@/db/schema';
import { and, desc, eq, gt } from 'drizzle-orm';
import { NewProduct, Product } from '../types/db';
import { BaseModel } from './base.model';

class ProductModel extends BaseModel<typeof products, Product, NewProduct> {
  constructor() {
    super(products, products.id);
  }

  async findAvailable() {
    return db
      .select()
      .from(products)
      .where(and(gt(products.stock, 0), eq(products.isActive, true)))
      .orderBy(desc(products.createdAt));
  }
}

export const productModel = new ProductModel();
