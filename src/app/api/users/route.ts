import { UserController } from '@/lib/controllers/user.controller';
import { apiResponse } from '@/lib/utils/api-response';
import { handleApiError } from '@/lib/utils/error-handler';
import { NextRequest } from 'next/server';

export async function GET() {
  try {
    const users = await UserController.getAllUsers();
    return apiResponse.ok(users);
  } catch (error) {
    return handleApiError(error);
  }
}

export async function POST(req: NextRequest) {
  try {
    const body = await req.json();
    const user = await UserController.createUser(body);
    return apiResponse.created(user);
  } catch (error) {
    return handleApiError(error);
  }
}
