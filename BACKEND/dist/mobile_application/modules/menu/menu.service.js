"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.isSoldOut = isSoldOut;
exports.assertOrderable = assertOrderable;
exports.listCategories = listCategories;
exports.listItems = listItems;
const supabase_1 = require("../../../core/config/supabase");
/** "Sold out today": the item stays visible but can't be ordered until soldOutUntil. */
function isSoldOut(row) {
    return !!row?.soldOutUntil && new Date(row.soldOutUntil).getTime() > Date.now();
}
/** Throws a 409 if any of these menu items can't be ordered right now. */
async function assertOrderable(menuItemIds) {
    if (!menuItemIds.length)
        return;
    const { data, error } = await supabase_1.supabase.from("MenuItem").select("*").in("id", menuItemIds);
    if (error)
        throw { status: 500, message: "Failed to check menu items" };
    const blocked = (data || []).filter((m) => m.isActive === false || isSoldOut(m));
    if (blocked.length) {
        throw {
            status: 409,
            code: "SOLD_OUT",
            message: `Sold out today: ${blocked.map((m) => m.title).join(", ")}`,
        };
    }
}
async function listCategories() {
    const { data, error } = await supabase_1.supabase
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
async function listItems(params) {
    const { category, search } = params;
    let query = supabase_1.supabase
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
    return (data || []).map((row) => ({
        id: row.slug, // Use slug as ID for frontend compatibility
        name: row.title,
        price: Number(row.basePrice),
        image: row.imageUrl || "assets/images/Chicken-Shawarma-8.jpg",
        categoryId: row.Category.slug,
        description: row.description,
        serverId: row.id,
        soldOut: isSoldOut(row),
        // Starred in the dashboard → "Bestseller" badge in the app.
        popular: row.isPopular === true,
    })) || [];
}
//# sourceMappingURL=menu.service.js.map