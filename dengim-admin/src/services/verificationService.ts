import {
    collection,
    getDocs,
    getDoc,
    doc,
    updateDoc,
    addDoc,
    query,
    limit,
    where,
    Timestamp,
    serverTimestamp,
} from "firebase/firestore";
import { db } from "@/lib/firebase";
import { VerificationRequest } from "@/types";

const COLLECTION = "verification_requests";
const USERS_COLLECTION = "users";

export const VerificationService = {
    getPendingRequests: async (limitCount: number = 50) => {
        try {
            const q = query(collection(db, COLLECTION), where("status", "==", "pending"), limit(200));
            const snapshot = await getDocs(q);

            const requests: VerificationRequest[] = await Promise.all(
                snapshot.docs.map(async (d) => {
                    const data = d.data();
                    let userProfilePhoto = "";
                    let userName = "Bilinmeyen Kullanıcı";
                    try {
                        const userDoc = await getDoc(doc(db, USERS_COLLECTION, data.userId));
                        if (userDoc.exists()) {
                            const userData = userDoc.data();
                            userProfilePhoto =
                                userData.photoUrls?.[0] || userData.photos?.[0] || userData.imageUrl || "";
                            userName = userData.name || "Bilinmeyen Kullanıcı";
                        }
                    } catch (err) {
                        console.error("Error fetching user profile for verification request:", err);
                    }
                    return {
                        id: d.id,
                        ...data,
                        userProfilePhoto,
                        userName,
                        createdAt: data.createdAt?.toDate ? data.createdAt.toDate() : new Date(),
                        resolvedAt: data.resolvedAt?.toDate ? data.resolvedAt.toDate() : undefined,
                    } as unknown as VerificationRequest;
                })
            );

            return requests.sort((a, b) => b.createdAt.getTime() - a.createdAt.getTime()).slice(0, limitCount);
        } catch (error) {
            console.error("Error fetching verification requests:", error);
            return [];
        }
    },

    approveRequest: async (requestId: string, userId: string) => {
        const requestRef = doc(db, COLLECTION, requestId);
        await updateDoc(requestRef, {
            status: "approved",
            resolvedAt: Timestamp.now(),
        });

        const userRef = doc(db, USERS_COLLECTION, userId);
        await updateDoc(userRef, {
            isVerified: true,
            updatedAt: Timestamp.now(),
        });

        await addDoc(collection(db, USERS_COLLECTION, userId, "notifications"), {
            title: "Mavi Tik Onaylandı! ✅",
            body: "Tebrikler! Profil doğrulamanız onaylandı ve Mavi Tik rozetiniz eklendi.",
            type: "system",
            createdAt: serverTimestamp(),
            isRead: false,
        }).catch(() => {});

        return true;
    },

    rejectRequest: async (requestId: string, userId: string, reason: string) => {
        const requestRef = doc(db, COLLECTION, requestId);
        await updateDoc(requestRef, {
            status: "rejected",
            rejectionReason: reason,
            resolvedAt: Timestamp.now(),
        });

        await addDoc(collection(db, USERS_COLLECTION, userId, "notifications"), {
            title: "Doğrulama Talebi Reddedildi",
            body: `Profil doğrulama talebiniz şu nedenle reddedildi: ${reason}`,
            type: "system",
            createdAt: serverTimestamp(),
            isRead: false,
        }).catch(() => {});

        return true;
    },
};
