import { db } from "@/lib/firebase";
import { doc, getDoc, setDoc } from "firebase/firestore";

export interface AppResources {
    privacyPolicyUrl: string;
    termsOfServiceUrl: string;
    supportEmail: string;
    whatsappNumber: string;
    instagramUrl: string;
    twitterUrl: string;
    appVersion: string;
    welcomeMessage: string;
    forceUpdate: boolean;
    maintenanceMode: boolean;
    maintenanceMessage: string;
    // Web Vitrin & Mağaza Linkleri
    playStoreUrl: string;
    playStoreEnabled: boolean;
    appStoreUrl: string;
    appStoreEnabled: boolean;
    // Yeni Yıl Konsepti (Admin'den her yıl tek tıkla aç/kapat)
    newYearThemeEnabled: boolean;
    newYearSnowEnabled: boolean;
    newYearBannerText: string;
    newYearBannerTextEn: string;
    // Opsiyonel Web Duyuru Çubuğu
    webAnnouncementEnabled: boolean;
    webAnnouncementText: string;
    updatedAt?: string;
}

export const DEFAULT_RESOURCES: AppResources = {
    privacyPolicyUrl: "https://dengim.app/privacy",
    termsOfServiceUrl: "https://dengim.app/terms",
    supportEmail: "support@dengim.app",
    whatsappNumber: "+905410000000",
    instagramUrl: "https://instagram.com/dengimapp",
    twitterUrl: "https://twitter.com/dengimapp",
    appVersion: "1.3.6",
    welcomeMessage: "Dengim'e hoş geldiniz! Yeni nesil arkadaşlık deneyimi.",
    forceUpdate: false,
    maintenanceMode: false,
    maintenanceMessage: "Şu anda bakım çalışması yapıyoruz. Lütfen daha sonra tekrar deneyin.",
    playStoreUrl: "https://play.google.com/store/apps/details?id=dengim.kim",
    playStoreEnabled: true,
    appStoreUrl: "",
    appStoreEnabled: false,
    newYearThemeEnabled: true,
    newYearSnowEnabled: true,
    newYearBannerText: "Mutlu Yıllar! Yeni yılda gerçek sesinle ruh eşini bul.",
    newYearBannerTextEn: "Happy New Year! Find your soulmate with your real voice.",
    webAnnouncementEnabled: false,
    webAnnouncementText: "",
};

function validateHttpsUrl(url: string, allowEmpty = true): boolean {
    const trimmed = url.trim();
    if (!trimmed) return allowEmpty;
    try {
        const parsed = new URL(trimmed);
        return parsed.protocol === "https:";
    } catch {
        return false;
    }
}

export const ResourceService = {
    async getResources(): Promise<AppResources> {
        try {
            const docRef = doc(db, "system", "resources");
            const docSnap = await getDoc(docRef);
            if (docSnap.exists()) {
                return { ...DEFAULT_RESOURCES, ...docSnap.data() } as AppResources;
            }
            return { ...DEFAULT_RESOURCES };
        } catch (error) {
            console.warn("ResourceService.getResources fallback to defaults:", error);
            return { ...DEFAULT_RESOURCES };
        }
    },

    async updateResources(resources: AppResources) {
        const urlsToCheck = [
            { label: "Gizlilik Sözleşmesi URL", val: resources.privacyPolicyUrl, allowEmpty: false },
            { label: "Kullanım Koşulları URL", val: resources.termsOfServiceUrl, allowEmpty: false },
            { label: "Google Play Store URL", val: resources.playStoreUrl, allowEmpty: true },
            { label: "App Store URL", val: resources.appStoreUrl, allowEmpty: true },
            { label: "Instagram URL", val: resources.instagramUrl, allowEmpty: true },
            { label: "Twitter/X URL", val: resources.twitterUrl, allowEmpty: true },
        ];

        for (const item of urlsToCheck) {
            if (!validateHttpsUrl(item.val || "", item.allowEmpty)) {
                throw new Error(`${item.label} geçerli bir https:// bağlantısı olmalıdır.`);
            }
        }

        const docRef = doc(db, "system", "resources");
        await setDoc(
            docRef,
            {
                ...resources,
                updatedAt: new Date().toISOString(),
            },
            { merge: true }
        );
    },
};
