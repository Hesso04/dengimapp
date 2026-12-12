import {
    collection,
    getDocs,
    getDoc,
    doc,
    updateDoc,
    setDoc,
    query,
    orderBy,
    limit,
    where,
    startAfter,
    increment,
    Timestamp,
} from "firebase/firestore";
import { httpsCallable } from "firebase/functions";
import { db, functions } from "@/lib/firebase";
import { User } from "@/types";

const USERS_COLLECTION = "users";

function mapUserDoc(docSnap: any): User {
    const data = docSnap.data();
    const photoList: string[] =
        data.photoUrls || data.photos || (data.profileImageUrl ? [data.profileImageUrl] : []) || [];

    let authProvider: User["authProvider"] = "email";
    if (data.googleId || data.authProvider === "google") authProvider = "google";
    else if (data.facebookId || data.authProvider === "facebook") authProvider = "facebook";
    else if (data.appleId || data.authProvider === "apple") authProvider = "apple";
    else if (data.phoneNumber || data.authProvider === "phone") authProvider = "phone";

    const tier = data.subscriptionTier || data.premiumTier || "free";

    return {
        id: docSnap.id,
        name: data.name || data.displayName || "İsimsiz Kullanıcı",
        email: data.email || "",
        phone: data.phoneNumber || data.phone || "",
        age: data.age || 18,
        gender: data.gender || "other",
        location: data.location || { city: data.city || "", country: data.country || "Türkiye" },
        photos: photoList,
        photoUrls: photoList,
        bio: data.bio || "",
        interests: data.interests || [],
        status: data.isBanned ? "banned" : data.isFrozen ? "suspended" : "active",
        isPremium: Boolean(data.isPremium),
        subscriptionTier: tier,
        premiumTier: tier,
        premiumExpiry: data.premiumExpiry?.toDate
            ? data.premiumExpiry.toDate()
            : data.premiumExpiresAt?.toDate
              ? data.premiumExpiresAt.toDate()
              : undefined,
        credits: data.credits || 0,
        authProvider,
        isVerified: Boolean(data.isVerified),
        reportCount: data.reportCount || 0,
        matchCount: data.matchCount || 0,
        messageCount: data.messageCount || 0,
        followersCount: data.followersCount || (Array.isArray(data.followers) ? data.followers.length : 0),
        followingCount: data.followingCount || (Array.isArray(data.following) ? data.following.length : 0),
        lastActive: data.lastActive?.toDate
            ? data.lastActive.toDate()
            : data.lastActive
              ? new Date(data.lastActive)
              : new Date(),
        createdAt: data.createdAt?.toDate
            ? data.createdAt.toDate()
            : data.createdAt
              ? new Date(data.createdAt)
              : new Date(),
        updatedAt: data.updatedAt?.toDate ? data.updatedAt.toDate() : new Date(),
    } as User;
}

export const UserService = {
    getUsers: async (lastDoc: any = null, pageSize: number = 20) => {
        try {
            let q = query(collection(db, USERS_COLLECTION), orderBy("createdAt", "desc"), limit(pageSize));
            if (lastDoc) {
                q = query(q, startAfter(lastDoc));
            }
            const snapshot = await getDocs(q);
            const users = snapshot.docs.map(mapUserDoc);
            return {
                users,
                lastDoc: snapshot.docs[snapshot.docs.length - 1] || null,
                hasMore: snapshot.docs.length === pageSize,
            };
        } catch (error) {
            console.error("Fetch Users Error:", error);
            throw error;
        }
    },

    getPremiumUsers: async (limitCount: number = 100): Promise<User[]> => {
        try {
            const q = query(collection(db, USERS_COLLECTION), where("isPremium", "==", true), limit(limitCount));
            const snapshot = await getDocs(q);
            return snapshot.docs.map(mapUserDoc);
        } catch (error) {
            console.error("Fetch Premium Users Error:", error);
            return [];
        }
    },

    getPendingVerifications: async (limitCount: number = 50): Promise<User[]> => {
        try {
            const q = query(
                collection(db, USERS_COLLECTION),
                where("isVerified", "==", false),
                where("isBanned", "==", false),
                limit(limitCount)
            );
            const snapshot = await getDocs(q);
            return snapshot.docs.map(mapUserDoc).filter((u) => (u.photoUrls?.length || 0) > 0);
        } catch (error) {
            console.error("Fetch Pending Verifications Error:", error);
            return [];
        }
    },

    getFlaggedBios: async (limitCount: number = 50): Promise<User[]> => {
        try {
            const q = query(collection(db, USERS_COLLECTION), where("bioFlagged", "==", true), limit(limitCount));
            const snapshot = await getDocs(q);
            return snapshot.docs.map(mapUserDoc);
        } catch (error) {
            console.error("Fetch Flagged Bios Error:", error);
            return [];
        }
    },

    updateUser: async (userId: string, data: Record<string, any>): Promise<boolean> => {
        try {
            const userRef = doc(db, USERS_COLLECTION, userId);
            await updateDoc(userRef, {
                ...data,
                updatedAt: new Date(),
            });
            return true;
        } catch (error) {
            console.error("Update User Error:", error);
            return false;
        }
    },

    updateUserStatus: async (
        userId: string,
        action: "ban" | "verify" | "suspend" | "activate",
        options?: { banDays?: number; reason?: string }
    ) => {
        try {
            const userRef = doc(db, USERS_COLLECTION, userId);
            const updates: Record<string, unknown> = {
                updatedAt: new Date(),
            };

            if (action === "ban") {
                updates.isBanned = true;
                updates.status = "banned";
                if (options?.reason) updates.banReason = options.reason;
                if (options?.banDays && options.banDays > 0) {
                    const exp = new Date();
                    exp.setDate(exp.getDate() + options.banDays);
                    updates.banExpiresAt = Timestamp.fromDate(exp);
                } else {
                    updates.banExpiresAt = null;
                }
            } else if (action === "verify") {
                updates.isVerified = true;
                updates.status = "active";
            } else if (action === "suspend") {
                updates.isFrozen = true;
                updates.status = "suspended";
            } else if (action === "activate") {
                updates.isBanned = false;
                updates.isFrozen = false;
                updates.status = "active";
                updates.banReason = null;
                updates.banExpiresAt = null;
            }

            await updateDoc(userRef, updates);
            return true;
        } catch (error) {
            console.error("Update User Status Error:", error);
            return false;
        }
    },

    deleteUser: async (userId: string): Promise<boolean> => {
        try {
            const callable = httpsCallable(functions, "adminDeleteUser");
            await callable({ userId });
            return true;
        } catch (error) {
            console.error("Hard Delete User Error:", error);
            return false;
        }
    },

    deleteUsersBatch: async (userIds: string[]): Promise<boolean> => {
        try {
            const callable = httpsCallable(functions, "adminDeleteUser");
            await Promise.all(userIds.map((userId) => callable({ userId })));
            return true;
        } catch (error) {
            console.error("Delete Users Batch Error:", error);
            return false;
        }
    },

    addCredits: async (userId: string, amount: number, reason: string = "Admin Kredi Tanımlama") => {
        try {
            const userRef = doc(db, USERS_COLLECTION, userId);
            await updateDoc(userRef, {
                credits: increment(amount),
                updatedAt: new Date(),
            });
            const txRef = doc(collection(db, USERS_COLLECTION, userId, "credit_transactions"));
            await setDoc(txRef, {
                amount,
                type: amount >= 0 ? "admin_grant" : "admin_deduct",
                description: reason,
                createdAt: new Date(),
            });
            return true;
        } catch (error) {
            console.error("Add Credits error:", error);
            return false;
        }
    },

    grantPremium: async (userId: string, tier: "free" | "gold" | "platinum", days: number = 30) => {
        try {
            const userRef = doc(db, USERS_COLLECTION, userId);
            if (tier === "free") {
                await updateDoc(userRef, {
                    isPremium: false,
                    subscriptionTier: "free",
                    premiumTier: "free",
                    premiumExpiry: null,
                    premiumExpiresAt: null,
                    updatedAt: new Date(),
                });
                return true;
            }

            const expiry = new Date(Date.now() + days * 24 * 60 * 60 * 1000);
            const expiryTs = Timestamp.fromDate(expiry);
            await updateDoc(userRef, {
                isPremium: true,
                subscriptionTier: tier,
                premiumTier: tier,
                premiumExpiry: expiryTs,
                premiumExpiresAt: expiryTs,
                updatedAt: new Date(),
            });
            return true;
        } catch (error) {
            console.error("Grant Premium error:", error);
            return false;
        }
    },
};
