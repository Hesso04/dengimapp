import {
    collection,
    getDocs,
    getDoc,
    getCountFromServer,
    doc,
    updateDoc,
    setDoc,
    query,
    limit,
    where,
    increment,
    Timestamp,
} from "firebase/firestore";
import { db } from "@/lib/firebase";

export interface PremiumConfig {
    goldMonthlyPrice: number;
    goldQuarterlyPrice: number;
    goldYearlyPrice: number;
    platinumMonthlyPrice: number;
    platinumQuarterlyPrice: number;
    platinumYearlyPrice: number;

    goldDailyLikes: number;
    goldDailySuperLikes: number;
    goldMaxPhotos: number;
    goldRewindsPerDay: number;
    goldCanBoost: boolean;
    goldVoiceMessage: boolean;
    goldReadReceipts: boolean;
    goldAdvancedFilters: boolean;
    goldNoAds: boolean;

    platinumDailyLikes: number;
    platinumDailySuperLikes: number;
    platinumMaxPhotos: number;
    platinumRewindsPerDay: number;
    platinumCanBoost: boolean;
    platinumVoiceMessage: boolean;
    platinumReadReceipts: boolean;
    platinumAdvancedFilters: boolean;
    platinumNoAds: boolean;
    platinumVideoCall: boolean;
    platinumSeeWhoLikedYou: boolean;
    platinumPrioritySupport: boolean;

    freeDailyLikes: number;
    freeDailySuperLikes: number;
    freeMaxPhotos: number;
    freeRewindsPerDay: number;

    creditEnabled: boolean;
    creditPerAdWatch: number;
    creditDailyLogin: number;
    creditStreakBonus: number;
    creditMaxAdsPerDay: number;
    creditCostSuperLike: number;
    creditCostBoost: number;
    creditCostSeeWhoLiked: number;
    creditCostUndoSwipe: number;

    updatedAt?: Date;
}

const PREMIUM_CONFIG_DOC = "premium_config";
const SYSTEM_COLLECTION = "system";

const defaultConfig: PremiumConfig = {
    goldMonthlyPrice: 149.99,
    goldQuarterlyPrice: 349.99,
    goldYearlyPrice: 999.99,
    platinumMonthlyPrice: 249.99,
    platinumQuarterlyPrice: 599.99,
    platinumYearlyPrice: 1699.99,

    goldDailyLikes: 100,
    goldDailySuperLikes: 5,
    goldMaxPhotos: 9,
    goldRewindsPerDay: 5,
    goldCanBoost: true,
    goldVoiceMessage: true,
    goldReadReceipts: true,
    goldAdvancedFilters: true,
    goldNoAds: true,

    platinumDailyLikes: 999999,
    platinumDailySuperLikes: 10,
    platinumMaxPhotos: 12,
    platinumRewindsPerDay: 999999,
    platinumCanBoost: true,
    platinumVoiceMessage: true,
    platinumReadReceipts: true,
    platinumAdvancedFilters: true,
    platinumNoAds: true,
    platinumVideoCall: true,
    platinumSeeWhoLikedYou: true,
    platinumPrioritySupport: true,

    freeDailyLikes: 25,
    freeDailySuperLikes: 0,
    freeMaxPhotos: 5,
    freeRewindsPerDay: 0,

    creditEnabled: true,
    creditPerAdWatch: 5,
    creditDailyLogin: 3,
    creditStreakBonus: 2,
    creditMaxAdsPerDay: 5,
    creditCostSuperLike: 5,
    creditCostBoost: 25,
    creditCostSeeWhoLiked: 15,
    creditCostUndoSwipe: 3,
};

export const PremiumService = {
    getConfig: async (): Promise<PremiumConfig> => {
        try {
            const docRef = doc(db, SYSTEM_COLLECTION, PREMIUM_CONFIG_DOC);
            const snapshot = await getDoc(docRef);
            if (snapshot.exists()) {
                return { ...defaultConfig, ...snapshot.data() } as PremiumConfig;
            }
            return defaultConfig;
        } catch (error) {
            console.error("Error fetching premium config:", error);
            return defaultConfig;
        }
    },

    updateConfig: async (config: Partial<PremiumConfig>) => {
        const docRef = doc(db, SYSTEM_COLLECTION, PREMIUM_CONFIG_DOC);
        await setDoc(docRef, { ...config, updatedAt: new Date() }, { merge: true });
        return true;
    },

    updateUserTier: async (userId: string, tier: "free" | "gold" | "platinum", expiryDays?: number) => {
        const userRef = doc(db, "users", userId);
        const updates: Record<string, any> = {
            subscriptionTier: tier,
            premiumTier: tier,
            isPremium: tier !== "free",
            updatedAt: new Date(),
        };
        if (tier !== "free" && expiryDays && expiryDays > 0) {
            const expiry = new Date();
            expiry.setDate(expiry.getDate() + expiryDays);
            const ts = Timestamp.fromDate(expiry);
            updates.premiumExpiry = ts;
            updates.premiumExpiresAt = ts;
        } else if (tier === "free") {
            updates.premiumExpiry = null;
            updates.premiumExpiresAt = null;
        }
        await updateDoc(userRef, updates);
        return true;
    },

    adjustUserCredits: async (userId: string, amount: number, reason: string) => {
        const userRef = doc(db, "users", userId);
        await updateDoc(userRef, {
            credits: increment(amount),
            updatedAt: new Date(),
        });

        const txRef = doc(collection(db, "users", userId, "credit_transactions"));
        await setDoc(txRef, {
            amount,
            description: `Admin: ${reason}`,
            type: amount >= 0 ? "admin_grant" : "admin_deduct",
            createdAt: new Date(),
        });
        return true;
    },

    getStats: async () => {
        try {
            const usersRef = collection(db, "users");
            const [goldSnap, platinumSnap, creditSampleSnap] = await Promise.allSettled([
                getCountFromServer(query(usersRef, where("subscriptionTier", "==", "gold"))),
                getCountFromServer(query(usersRef, where("subscriptionTier", "==", "platinum"))),
                getDocs(query(usersRef, where("credits", ">", 0), limit(250))),
            ]);

            const goldCount = goldSnap.status === "fulfilled" ? goldSnap.value.data().count : 0;
            const platinumCount = platinumSnap.status === "fulfilled" ? platinumSnap.value.data().count : 0;

            let totalCredits = 0;
            let totalCreditUsers = 0;
            if (creditSampleSnap.status === "fulfilled") {
                creditSampleSnap.value.docs.forEach((d) => {
                    const credits = d.data().credits || 0;
                    if (credits > 0) {
                        totalCredits += credits;
                        totalCreditUsers++;
                    }
                });
            }

            return {
                goldCount,
                platinumCount,
                totalPremium: goldCount + platinumCount,
                totalCreditsInCirculation: totalCredits,
                avgCreditsPerUser: totalCreditUsers > 0 ? Math.round(totalCredits / totalCreditUsers) : 0,
                creditUsers: totalCreditUsers,
            };
        } catch (error) {
            console.error("Error fetching premium stats:", error);
            return {
                goldCount: 0,
                platinumCount: 0,
                totalPremium: 0,
                totalCreditsInCirculation: 0,
                avgCreditsPerUser: 0,
                creditUsers: 0,
            };
        }
    },
};
