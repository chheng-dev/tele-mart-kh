import { NextResponse } from 'next/server';

export const apiResponse = {
  ok: (data: unknown, status = 200) =>
    NextResponse.json({ success: true, data }, { status }),
  created: (data: unknown) => apiResponse.ok(data, 201),
  error: (message: string, status = 500) =>
    NextResponse.json({ success: false, error: message }, { status })
};
