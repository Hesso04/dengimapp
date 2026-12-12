import { doc, getDoc, setDoc } from "firebase/firestore";
import { db } from "@/lib/firebase";

const SETTINGS_COLLECTION = "settings";
const MODERATION_DOC = "moderation";

export interface ModerationSettings {
    profanityFilter: boolean;
    aiPhotoCheck: boolean;
    autoShadowBan: boolean;
    reportThreshold: number;
    bannedWords?: string[];
}

const DEFAULT_MODERATION: ModerationSettings = {
    profanityFilter: true,
    aiPhotoCheck: false,
    autoShadowBan: true,
    reportThreshold: 5,
    bannedWords: ["sik", "siktir", "amk", "orospu", "piç", "whatsapp", "bahis", "kumar", "eskort"],
};

export const SettingsService = {
    getModerationSettings: async (): Promise<ModerationSettings> => {
        try {
            const docRef = doc(db, SETTINGS_COLLECTION, MODERATION_DOC);
            const snapshot = await getDoc(docRef);
            if (snapshot.exists()) {
                return { ...DEFAULT_MODERATION, ...snapshot.data() } as ModerationSettings;
            }
            await setDoc(docRef, DEFAULT_MODERATION);
            return DEFAULT_MODERATION;
        } catch (error) {
            console.error("Error fetching moderation settings:", error);
            return DEFAULT_MODERATION;
        }
    },

    updateModerationSettings: async (settings: Partial<ModerationSettings>) => {
        const docRef = doc(db, SETTINGS_COLLECTION, MODERATION_DOC);
        await setDoc(
            docRef,
            {
                ...settings,
                updatedAt: new Date(),
            },
            { merge: true }
        );
        return true;
    },
};
