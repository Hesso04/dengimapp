import { db } from "@/lib/firebase";
import { PromoCode } from "@/types";
import {
    collection,
    doc,
    getDoc,
    getDocs,
    setDoc,
    updateDoc,
    deleteDoc,
    query,
    orderBy,
    limit,
    Timestamp,
    serverTimestamp,
} from "firebase/firestore";

export class PromoService {
    private static COLLECTION = "promo_codes";

    static async getPromoCodes(): Promise<PromoCode[]> {
        try {
            const q = query(collection(db, this.COLLECTION), orderBy("createdAt", "desc"), limit(100));
            const snapshot = await getDocs(q);

            return snapshot.docs.map((docSnap) => {
                const data = docSnap.data();
                return {
                    id: docSnap.id,
                    code: data.code || docSnap.id,
                    creditAmount: data.creditAmount || data.discountValue || 0,
                    maxUses: data.maxUses || 100,
                    usedCount: data.usedCount || (data.usedBy ? data.usedBy.length : 0),
                    usedBy: data.usedBy || [],
                    isActive: data.isActive !== false,
                    createdBy: data.createdBy || "Admin",
                    createdAt: data.createdAt?.toDate ? data.createdAt.toDate() : new Date(),
                    expiresAt: data.expiresAt?.toDate ? data.expiresAt.toDate() : null,
                } as PromoCode;
            });
        } catch (error) {
            console.error("Promo kodları çekilirken hata:", error);
            return [];
        }
    }

    static async createPromoCode(data: {
        code: string;
        creditAmount: number;
        maxUses: number;
        expiresAt?: string;
    }): Promise<{ ok: boolean; error?: string }> {
        try {
            const codeId = data.code.trim().toUpperCase().replace(/[^A-Z0-9_-]/g, "");
            if (!codeId || codeId.length < 3) {
                return { ok: false, error: "Kod en az 3 geçerli karakter (A-Z, 0-9, -, _) içermelidir." };
            }

            const promoRef = doc(db, this.COLLECTION, codeId);
            const existing = await getDoc(promoRef);
            if (existing.exists()) {
                return { ok: false, error: `"${codeId}" promosyon kodu zaten mevcut.` };
            }

            const creditAmount = Number(data.creditAmount);
            const maxUses = Number(data.maxUses);
            if (!Number.isFinite(creditAmount) || creditAmount <= 0 || !Number.isFinite(maxUses) || maxUses <= 0) {
                return { ok: false, error: "Kredi ve kullanım limiti 0'dan büyük olmalıdır." };
            }

            const payload: Record<string, unknown> = {
                code: codeId,
                creditAmount,
                maxUses,
                usedCount: 0,
                usedBy: [],
                isActive: true,
                createdAt: serverTimestamp(),
            };

            if (data.expiresAt) {
                payload.expiresAt = Timestamp.fromDate(new Date(data.expiresAt));
            }

            await setDoc(promoRef, payload);
            return { ok: true };
        } catch (error) {
            console.error("Promo kodu oluşturulurken hata:", error);
            return { ok: false, error: "Promo kodu oluşturulamadı." };
        }
    }

    static async toggleStatus(id: string, currentIsActive: boolean): Promise<boolean> {
        try {
            const promoRef = doc(db, this.COLLECTION, id);
            await updateDoc(promoRef, {
                isActive: !currentIsActive,
            });
            return true;
        } catch (error) {
            console.error("Promo kodu durumu değiştirilirken hata:", error);
            return false;
        }
    }

    static async deletePromoCode(id: string): Promise<boolean> {
        try {
            const promoRef = doc(db, this.COLLECTION, id);
            await deleteDoc(promoRef);
            return true;
        } catch (error) {
            console.error("Promo kodu silinirken hata:", error);
            return false;
        }
    }
}
