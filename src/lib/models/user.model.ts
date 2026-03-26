import { db } from '@/db';
import { users } from '@/db/schema';
import { eq } from 'drizzle-orm';
import type { NewUser, User } from '../types/db';
import { BaseModel } from './base.model';

export class UserModel extends BaseModel<typeof users, User, NewUser> {
  constructor() {
    super(users, users.id);
  }

  async findByTelegramId(telegramId: string): Promise<User | null> {
    const [user] = await db
      .select()
      .from(users)
      .where(eq(users.telegramId, telegramId));
    return user ?? null;
  }

  async findByName(name: string): Promise<User[]> {
    return db.select().from(users).where(eq(users.name, name));
  }
}

export const userModel = new UserModel();
