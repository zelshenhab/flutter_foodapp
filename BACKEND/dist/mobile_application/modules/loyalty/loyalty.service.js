"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.getUserLoyalty = getUserLoyalty;
exports.calculatePointsEarned = calculatePointsEarned;
exports.applyLedgerEntry = applyLedgerEntry;
exports.awardLoyaltyPoints = awardLoyaltyPoints;
exports.awardWelcomeBonus = awardWelcomeBonus;
exports.calculatePointsRedemption = calculatePointsRedemption;
exports.redeemLoyaltyPoints = redeemLoyaltyPoints;
exports.reverseOrderLoyalty = reverseOrderLoyalty;
const supabase_1 = require("../../../core/config/supabase");
/* ======================================================
   GET LOYALTY INFORMATION
====================================================== */
async function getUserLoyalty(userId) {
    const { data: user, error: userError } = await supabase_1.supabase
        .from("User")
        .select("loyaltyPoints, totalPointsEarned, totalPointsRedeemed")
        .eq("id", userId)
        .single();
    if (userError || !user) {
        throw {
            status: 500,
            message: "Failed to fetch loyalty points",
        };
    }
    const { data: settings, error: settingsError } = await supabase_1.supabase
        .from("LoyaltySettings")
        .select("*")
        .limit(1)
        .maybeSingle();
    if (settingsError) {
        console.error("Failed to fetch loyalty settings:", settingsError);
    }
    const { data: transactions, error: transactionsError, } = await supabase_1.supabase
        .from("LoyaltyTransaction")
        .select("*")
        .eq("userId", userId)
        .order("createdAt", { ascending: false })
        .limit(20);
    if (transactionsError) {
        console.error("Failed to fetch loyalty transactions:", transactionsError);
    }
    const normalizedSettings = {
        pointsPerThousand: Number(settings?.pointsperthousand ?? 50),
        minRedeemPoints: Number(settings?.minredeempoints ?? 100),
        maxRedeemPercent: Number(settings?.maxredeempercent ?? 30),
    };
    return {
        points: Number(user.loyaltyPoints ?? 0),
        totalEarned: Number(user.totalPointsEarned ?? 0),
        totalRedeemed: Number(user.totalPointsRedeemed ?? 0),
        settings: normalizedSettings,
        transactions: transactions ?? [],
    };
}
/* ======================================================
   CALCULATE EARNED POINTS
====================================================== */
function calculatePointsEarned(orderTotal, pointsPerThousand = 50) {
    return Math.floor((Number(orderTotal) / 1000) *
        Number(pointsPerThousand));
}
/**
 * Records the transaction row FIRST and only then changes the balance.
 * The row is the "claim": if it already exists for this order (or the unique
 * index rejects a racing duplicate) nothing is applied, so points can never
 * be given or taken twice for the same order. If the balance update fails, the
 * row is removed so a later retry starts clean.
 */
async function applyLedgerEntry(e) {
    const referenceid = e.referenceid ?? null;
    if (referenceid !== null || e.oncePerUser) {
        let q = supabase_1.supabase.from("LoyaltyTransaction").select("id").eq("type", e.type).limit(1);
        q = referenceid !== null ? q.eq("referenceid", referenceid) : q.eq("userId", e.userId);
        const { data: existing, error } = await q;
        if (error) {
            console.error("Loyalty duplicate check failed:", error);
            throw { status: 500, message: "Failed to check loyalty history" };
        }
        if (existing?.length)
            return { applied: 0, duplicate: true };
    }
    const { data: user, error: userError } = await supabase_1.supabase
        .from("User")
        .select("loyaltyPoints, totalPointsEarned, totalPointsRedeemed")
        .eq("id", e.userId)
        .single();
    if (userError || !user)
        throw { status: 500, message: "Failed to fetch user" };
    const balance = Math.max(0, Number(user.loyaltyPoints ?? 0));
    const points = Math.trunc(e.amount(balance));
    if (points === 0)
        return { applied: 0, newBalance: balance };
    const { data: tx, error: txError } = await supabase_1.supabase
        .from("LoyaltyTransaction")
        .insert({ userId: e.userId, points, type: e.type, referenceid, description: e.description })
        .select("id")
        .single();
    if (txError) {
        if (txError.code === "23505")
            return { applied: 0, duplicate: true };
        console.error("Failed to record loyalty transaction:", txError);
        throw { status: 500, message: "Failed to record loyalty transaction" };
    }
    const newBalance = Math.max(0, balance + points);
    const t = e.totals?.(points) ?? {};
    const { error: updateError } = await supabase_1.supabase
        .from("User")
        .update({
        loyaltyPoints: newBalance,
        totalPointsEarned: Math.max(0, Number(user.totalPointsEarned ?? 0) + (t.earned ?? 0)),
        totalPointsRedeemed: Math.max(0, Number(user.totalPointsRedeemed ?? 0) + (t.redeemed ?? 0)),
    })
        .eq("id", e.userId);
    if (updateError) {
        await supabase_1.supabase.from("LoyaltyTransaction").delete().eq("id", tx.id);
        console.error("Failed to update loyalty balance:", updateError);
        throw { status: 500, message: "Failed to update loyalty balance" };
    }
    return { applied: points, newBalance };
}
/* ======================================================
   AWARD POINTS AFTER SUCCESSFUL PAYMENT
====================================================== */
async function awardLoyaltyPoints(userId, orderId, orderTotal) {
    const { data: settings, error: settingsError } = await supabase_1.supabase
        .from("LoyaltySettings")
        .select("pointsperthousand")
        .limit(1)
        .maybeSingle();
    if (settingsError)
        console.error("Failed to fetch loyalty settings:", settingsError);
    const pointsEarned = calculatePointsEarned(Number(orderTotal), Number(settings?.pointsperthousand ?? 50));
    if (pointsEarned <= 0)
        return { pointsEarned: 0 };
    const r = await applyLedgerEntry({
        userId,
        type: "earned",
        referenceid: orderId,
        description: `Earned ${pointsEarned} points from order #${orderId}`,
        amount: () => pointsEarned,
        totals: (p) => ({ earned: p }),
    });
    if (r.duplicate)
        return { pointsEarned: 0, alreadyAwarded: true };
    return { pointsEarned: r.applied, newBalance: r.newBalance };
}
/* ======================================================
   WELCOME BONUS
====================================================== */
async function awardWelcomeBonus(userId) {
    // Configurable from the admin dashboard (LoyaltySettings.welcomebonus).
    const { data: loyaltySettings } = await supabase_1.supabase.from("LoyaltySettings").select("*").limit(1).maybeSingle();
    const welcomePoints = Number(loyaltySettings?.welcomebonus ?? 100);
    if (!(welcomePoints > 0))
        return { pointsEarned: 0, alreadyAwarded: false };
    try {
        const r = await applyLedgerEntry({
            userId,
            type: "welcome",
            oncePerUser: true,
            description: `Welcome bonus: ${welcomePoints} points`,
            amount: () => welcomePoints,
            totals: (p) => ({ earned: p }),
        });
        if (r.duplicate)
            return { pointsEarned: 0, alreadyAwarded: true };
        return { pointsEarned: r.applied, newBalance: r.newBalance, success: true };
    }
    catch (error) {
        // Never block sign-up because of the bonus.
        console.error("❌ Unexpected error in awardWelcomeBonus:", error);
        return { pointsEarned: 0, error: String(error) };
    }
}
/* ======================================================
   CALCULATE POINTS REDEMPTION
====================================================== */
async function calculatePointsRedemption(cartTotal, requestedPoints, userId) {
    const safeCartTotal = Math.max(0, Number(cartTotal ?? 0));
    const safeRequestedPoints = Math.max(0, Math.floor(Number(requestedPoints ?? 0)));
    const { data: user, error: userError } = await supabase_1.supabase
        .from("User")
        .select("loyaltyPoints")
        .eq("id", userId)
        .single();
    if (userError || !user) {
        throw {
            status: 500,
            message: "Failed to fetch user loyalty balance",
        };
    }
    const { data: settings, error: settingsError } = await supabase_1.supabase
        .from("LoyaltySettings")
        .select("minredeempoints, maxredeempercent")
        .limit(1)
        .maybeSingle();
    if (settingsError) {
        console.error("Failed to fetch loyalty settings:", settingsError);
    }
    const availablePoints = Math.max(0, Number(user.loyaltyPoints ?? 0));
    const minRedeem = Number(settings?.minredeempoints ?? 100);
    const maxRedeemPercent = Number(settings?.maxredeempercent ?? 30);
    const maxPointsByOrder = Math.floor((safeCartTotal * maxRedeemPercent) / 100);
    let maxRedeemablePoints = Math.min(availablePoints, maxPointsByOrder);
    maxRedeemablePoints =
        Math.floor(maxRedeemablePoints / 100) *
            100;
    let pointsToRedeem = Math.min(safeRequestedPoints, maxRedeemablePoints);
    pointsToRedeem =
        Math.floor(pointsToRedeem / 100) * 100;
    if (pointsToRedeem > 0 &&
        pointsToRedeem < minRedeem) {
        pointsToRedeem = 0;
    }
    return {
        availablePoints,
        requestedPoints: safeRequestedPoints,
        appliedPoints: pointsToRedeem,
        discountAmount: pointsToRedeem,
        minRedeem,
        maxRedeemPercent,
        maxPossiblePoints: maxRedeemablePoints,
    };
}
/* ======================================================
   REDEEM POINTS AFTER SUCCESSFUL PAYMENT
====================================================== */
async function redeemLoyaltyPoints(userId, pointsToRedeem, orderId) {
    const safePoints = Math.max(0, Math.floor(Number(pointsToRedeem)));
    if (safePoints <= 0)
        throw { status: 400, message: "Invalid loyalty points amount" };
    const r = await applyLedgerEntry({
        userId,
        type: "redeemed",
        referenceid: orderId ?? null,
        description: orderId
            ? `Redeemed ${safePoints} points for order #${orderId}`
            : `Redeemed ${safePoints} points`,
        // The cart already checked the balance. If it dropped since (two orders at
        // once), take what is left instead of failing a payment that went through.
        amount: (balance) => -Math.min(safePoints, balance),
        totals: (p) => ({ redeemed: -p }),
    });
    if (r.duplicate)
        return { redeemedPoints: 0, alreadyRedeemed: true };
    return { redeemedPoints: -r.applied, discountAmount: safePoints, newBalance: r.newBalance };
}
/* ======================================================
   REVERSE POINTS WHEN A PAID ORDER IS CANCELLED / REFUNDED
====================================================== */
/**
 * Undoes what an order did to the customer's points:
 * - takes back the points the order earned (never below zero: if the customer
 *   already spent them, only what is left is taken), and
 * - gives back the points the customer spent on it.
 * Safe to call any number of times: each part happens at most once per order.
 */
async function reverseOrderLoyalty(orderId) {
    const { data: txs, error } = await supabase_1.supabase
        .from("LoyaltyTransaction")
        .select("userId, points, type")
        .eq("referenceid", orderId)
        .in("type", ["earned", "redeemed"]);
    if (error) {
        console.error("Failed to load order loyalty:", error);
        throw { status: 500, message: "Failed to load order loyalty" };
    }
    let pointsTakenBack = 0;
    let pointsRefunded = 0;
    for (const tx of txs ?? []) {
        const pts = Math.abs(Number(tx.points ?? 0));
        if (!pts)
            continue;
        if (tx.type === "earned") {
            const r = await applyLedgerEntry({
                userId: tx.userId,
                type: "earned_reversed",
                referenceid: orderId,
                description: `Order #${orderId} cancelled: earned points taken back`,
                amount: (balance) => -Math.min(pts, balance),
                totals: (p) => ({ earned: p }),
            });
            pointsTakenBack += -r.applied;
        }
        else {
            const r = await applyLedgerEntry({
                userId: tx.userId,
                type: "redeemed_refund",
                referenceid: orderId,
                description: `Order #${orderId} cancelled: spent points returned`,
                amount: () => pts,
                totals: (p) => ({ redeemed: -p }),
            });
            pointsRefunded += r.applied;
        }
    }
    return { pointsTakenBack, pointsRefunded };
}
//# sourceMappingURL=loyalty.service.js.map