import { z } from 'zod';

export const createProductSchema = z.object({
  name: z.string().min(3),
  price: z.number().positive(),
  description: z.string().optional(),
  imageUrl: z.string().optional(),
  stock: z.number().default(999),
  isActive: z.boolean().default(true),
  currency: z.string().default('KHR')
});
