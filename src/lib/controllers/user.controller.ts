import { userModel } from '@/lib/models/user.model';
import type { UserUpdate } from '@/lib/types/db';
import {
  CreateUserInput,
  createUserSchema
} from '@/lib/validators/user.validator';

export class UserController {
  static async getAllUsers() {
    return userModel.findAll();
  }

  static async getUserById(id: number) {
    return userModel.findById(id);
  }

  static async createUser(data: CreateUserInput) {
    const validated = createUserSchema.parse(data);
    return userModel.create(validated);
  }

  static async updateUser(id: number, data: UserUpdate) {
    return userModel.update(id, data);
  }

  static async deleteUser(id: number) {
    return userModel.delete(id);
  }
}
