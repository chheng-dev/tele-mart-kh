import { productModel } from '@/lib/models/product.model';
import { apiResponse } from '@/lib/utils/api-response';
import { createProductSchema } from '@/lib/validators/product.validator';
import { NextRequest } from 'next/server';
import slugify from 'slugify';

export async function GET() {
  const products = await productModel.findAll();
  return apiResponse.ok(products);
}

export async function POST(req: NextRequest) {
  const body = await req.json();
  const data = createProductSchema.parse(body);
  const product = await productModel.create({
    ...data,
    slug: slugify(data.name, { lower: true }),
    price: data.price.toString()
  });
  return apiResponse.created(product);
}
