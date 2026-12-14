import { supabase } from "../../../core/config/supabase";

/** "Sold out today": the item stays visible but can't be ordered until soldOutUntil. */
export function isSoldOut(row: { soldOutUntil?: string | null }) {
  return !!row?.soldOutUntil && new Date(row.soldOutUntil).getTime() > Date.now();
}

/** Throws a 409 if any of these menu items can't be ordered right now. */
export async function assertOrderable(menuItemIds: number[]) {
  if (!menuItemIds.length) return;
  const { data, error } = await supabase.from("MenuItem").select("*").in("id", menuItemIds);
  if (error) throw { status: 500, message: "Failed to check menu items" };
  const blocked = (data || []).filter((m: any) => m.isActive === false || isSoldOut(m));
  if (blocked.length) {
    throw {
      status: 409,
      code: "SOLD_OUT",
      message: `Sold out today: ${blocked.map((m: any) => m.title).join(", ")}`,
    };
  }
}

export async function listCategories() {
  const { data, error } = await supabase
    .from('Category')
    .select('*')
    .order('position', { ascending: true });

  if (error) {
    throw { status: 500, message: "Failed to fetch categories" };
  }

  // Transform to match frontend expectations
  return data?.map(cat => ({
    id: cat.slug, // Use slug as ID for frontend compatibility
    title: cat.title,
  })) || [];
}

/**
 * Order set by drag & drop in the dashboard (MenuItem.position, migration 005).
 * Items without a position keep the old order (popular first) after them.
 */
export function byPosition<T extends { position?: number | null }>(rows: T[]): T[] {
  const big = Number.MAX_SAFE_INTEGER;
  return rows
    .map((r, i) => ({ r, i }))
    .sort((a, b) => (a.r.position ?? big) - (b.r.position ?? big) || a.i - b.i)
    .map((x) => x.r);
}

export async function listItems(params: { category?: string; search?: string }) {
  const { category, search } = params;
  
  let query = supabase
    .from('MenuItem')
    .select(`
      *,
      Category!inner(id, title, slug)
    `)
    .eq('isActive', true);

  if (category) {
    query = query.eq('Category.slug', category);
  }

  if (search) {
    query = query.ilike('title', `%${search}%`);
  }

  query = query.order('isPopular', { ascending: false })
               .order('id', { ascending: true });

  const { data, error } = await query;

  if (error) {
    throw { status: 500, message: "Failed to fetch menu items" };
  }

  // Transform to match frontend expectations
  return byPosition(data || []).map((row) => ({
    id: row.slug, // Use slug as ID for frontend compatibility
    name: row.title,
    price: Number(row.basePrice),
    // No photo → "" (the app shows its own placeholder).
    image: row.imageUrl || "",
    categoryId: row.Category.slug,
    description: row.description,
    serverId: row.id,
    soldOut: isSoldOut(row),
    // Starred in the dashboard → "Bestseller" badge in the app.
    popular: row.isPopular === true,
  })) || [];
}