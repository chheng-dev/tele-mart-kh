import { z } from 'zod';

export const createUserSchema = z.object({
  telegramId: z.string().min(1).max(64),
  name: z.string().max(100).optional(),
  phone: z.string().max(20).optional()
});

export type CreateUserInput = z.infer<typeof createUserSchema>;
