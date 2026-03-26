// types/db.ts
import { InferInsertModel, InferSelectModel } from 'drizzle-orm';
import * as schema from '../../db/schema';

export type User = InferSelectModel<typeof schema.users>;
export type NewUser = InferInsertModel<typeof schema.users>;
export type UserUpdate = Partial<NewUser>;

export type Product = InferSelectModel<typeof schema.products>;
export type NewProduct = InferInsertModel<typeof schema.products>;
export type ProductUpdate = Partial<NewProduct>;

export type Order = InferSelectModel<typeof schema.orders>;
export type NewOrder = InferInsertModel<typeof schema.orders>;
export type OrderUpdate = Partial<NewOrder>;

export type OrderItem = InferSelectModel<typeof schema.orderItems>;
export type NewOrderItem = InferInsertModel<typeof schema.orderItems>;
export type OrderItemUpdate = Partial<NewOrderItem>;

export type Payment = InferSelectModel<typeof schema.payments>;
export type NewPayment = InferInsertModel<typeof schema.payments>;
export type PaymentUpdate = Partial<NewPayment>;
