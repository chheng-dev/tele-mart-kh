import { ZodError } from 'zod';
import { NextResponse } from 'next/server';
import { apiResponse } from './api-response';

function formatZodError(error: ZodError): string {
  const issues = error.issues.map((i) => `${i.path.join('.')}: ${i.message}`);
  return issues.length > 0 ? issues.join('; ') : 'Validation failed';
}

export function handleApiError(error: unknown): NextResponse {
  if (error instanceof ZodError) {
    return apiResponse.error(formatZodError(error), 400);
  }

  const pgError = error as { code?: string; message?: string };
  if (pgError?.code === '23505') {
    return apiResponse.error(
      'Resource already exists (unique constraint violated)',
      409
    );
  }
  if (pgError?.code === '23503') {
    return apiResponse.error(
      'Referenced resource not found (foreign key violated)',
      409
    );
  }
  if (pgError?.code === '22P02') {
    return apiResponse.error('Invalid data format', 400);
  }

  const message =
    error instanceof Error ? error.message : 'Internal server error';
  return apiResponse.error(message, 500);
}
