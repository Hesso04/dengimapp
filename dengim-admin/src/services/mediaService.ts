import { ref, listAll, getMetadata, getDownloadURL, deleteObject } from "firebase/storage";
import { collection, getDocs, doc, getDoc, updateDoc, arrayRemove, query, orderBy, limit } from "firebase/firestore";
import { storage, db } from "@/lib/firebase";
import { MediaItem, StorageStats } from "@/types";

export const MediaService = {
    getAllMedia: async (): Promise<{ items: MediaItem[]; stats: StorageStats }> => {
        try {
            const mediaMap = new Map<string, MediaItem>();
            let totalSizeBytes = 0;
            let imagesCount = 0;
            let videosCount = 0;
            let audioCount = 0;

            const storageFolders = ["user_photos", "chat_media"];
            for (const folderName of storageFolders) {
                try {
                    const folderRef = ref(storage, folderName);
                    const res = await listAll(folderRef);

                    for (const userFolderRef of res.prefixes.slice(0, 50)) {
                        const userId = userFolderRef.name;
                        let userName = "Kullanıcı";
                        let userEmail = "";
                        let userPhoto = "";

                        try {
                            const userDoc = await getDoc(doc(db, "users", userId));
                            if (userDoc.exists()) {
                                const uData = userDoc.data();
                                userName = uData.name || userName;
                                userEmail = uData.email || userEmail;
                                const pList = uData.photoUrls || uData.photos || [];
                                userPhoto = pList.length > 0 ? pList[0] : "";
                            }
                        } catch {
                            // Continue
                        }

                        const itemsRes = await listAll(userFolderRef);
                        for (const itemRef of itemsRes.items) {
                            try {
                                const meta = await getMetadata(itemRef);
                                const downloadUrl = await getDownloadURL(itemRef);
                                const size = meta.size || 0;
                                const contentType = meta.contentType || "image/jpeg";

                                let type: "image" | "video" | "audio" | "other" = "image";
                                if (contentType.startsWith("video/")) type = "video";
                                else if (contentType.startsWith("audio/")) type = "audio";

                                mediaMap.set(downloadUrl, {
                                    id: itemRef.fullPath,
                                    url: downloadUrl,
                                    fullPath: itemRef.fullPath,
                                    fileName: itemRef.name,
                                    userId,
                                    userName,
                                    userEmail,
                                    userPhoto,
                                    size,
                                    contentType,
                                    timeCreated: meta.timeCreated ? new Date(meta.timeCreated) : new Date(),
                                    type,
                                });
                            } catch {
                                // Ignore unreadable item
                            }
                        }
                    }
                } catch {
                    // Folder might not exist yet
                }
            }

            try {
                const usersSnap = await getDocs(
                    query(collection(db, "users"), orderBy("createdAt", "desc"), limit(100))
                );
                usersSnap.docs.forEach((uDoc) => {
                    const uData = uDoc.data();
                    const userId = uDoc.id;
                    const userName = uData.name || "Kullanıcı";
                    const userEmail = uData.email || "";
                    const photos: string[] = uData.photoUrls || uData.photos || [];

                    photos.forEach((photoUrl, idx) => {
                        if (photoUrl && typeof photoUrl === "string" && !mediaMap.has(photoUrl)) {
                            mediaMap.set(photoUrl, {
                                id: `firestore_${userId}_photo_${idx}`,
                                url: photoUrl,
                                fullPath: `firestore_photo:${userId}`,
                                fileName: `Profil Fotoğrafı #${idx + 1}`,
                                userId,
                                userName,
                                userEmail,
                                userPhoto: photos[0] || photoUrl,
                                size: 0,
                                contentType: "image/jpeg",
                                timeCreated: uData.createdAt?.toDate ? uData.createdAt.toDate() : new Date(),
                                type: "image",
                            });
                        }
                    });

                    if (uData.videoUrl && typeof uData.videoUrl === "string" && !mediaMap.has(uData.videoUrl)) {
                        mediaMap.set(uData.videoUrl, {
                            id: `firestore_${userId}_video`,
                            url: uData.videoUrl,
                            fullPath: `firestore_video:${userId}`,
                            fileName: "Video Profil",
                            userId,
                            userName,
                            userEmail,
                            userPhoto: photos[0] || "",
                            size: 0,
                            contentType: "video/mp4",
                            timeCreated: uData.createdAt?.toDate ? uData.createdAt.toDate() : new Date(),
                            type: "video",
                        });
                    }

                    if (
                        uData.profileVoiceUrl &&
                        typeof uData.profileVoiceUrl === "string" &&
                        !mediaMap.has(uData.profileVoiceUrl)
                    ) {
                        mediaMap.set(uData.profileVoiceUrl, {
                            id: `firestore_${userId}_voice`,
                            url: uData.profileVoiceUrl,
                            fullPath: `firestore_voice:${userId}`,
                            fileName: "Ses Profili",
                            userId,
                            userName,
                            userEmail,
                            userPhoto: photos[0] || "",
                            size: 0,
                            contentType: "audio/m4a",
                            timeCreated: uData.createdAt?.toDate ? uData.createdAt.toDate() : new Date(),
                            type: "audio",
                        });
                    }
                });
            } catch (fsErr) {
                console.warn("Firestore photos fetch warning:", fsErr);
            }

            const items = Array.from(mediaMap.values());
            items.forEach((item) => {
                totalSizeBytes += item.size;
                if (item.type === "video") videosCount++;
                else if (item.type === "audio") audioCount++;
                else imagesCount++;
            });

            items.sort((a, b) => b.timeCreated.getTime() - a.timeCreated.getTime());

            const formattedSize =
                totalSizeBytes >= 1024 * 1024 * 1024
                    ? `${(totalSizeBytes / (1024 * 1024 * 1024)).toFixed(2)} GB`
                    : `${(totalSizeBytes / (1024 * 1024)).toFixed(2)} MB`;

            return {
                items,
                stats: {
                    totalFiles: items.length,
                    totalSizeBytes,
                    formattedSize,
                    imagesCount,
                    videosCount,
                    audioCount,
                },
            };
        } catch (error) {
            console.error("GetAllMedia error:", error);
            return {
                items: [],
                stats: {
                    totalFiles: 0,
                    totalSizeBytes: 0,
                    formattedSize: "0 MB",
                    imagesCount: 0,
                    videosCount: 0,
                    audioCount: 0,
                },
            };
        }
    },

    deleteMedia: async (fullPath: string, url?: string, userId?: string): Promise<boolean> => {
        let deletedAny = false;

        if (fullPath && !fullPath.startsWith("firestore_") && !fullPath.startsWith("firestore")) {
            const fileRef = ref(storage, fullPath);
            await deleteObject(fileRef);
            deletedAny = true;
        }

        const resolvedUserId =
            userId || (fullPath?.includes(":") ? fullPath.split(":")[1] : undefined);

        if (resolvedUserId && url) {
            const userRef = doc(db, "users", resolvedUserId);
            const userSnap = await getDoc(userRef);
            if (userSnap.exists()) {
                const uData = userSnap.data();
                const updates: Record<string, any> = {};
                if (Array.isArray(uData.photoUrls) && uData.photoUrls.includes(url)) {
                    updates.photoUrls = arrayRemove(url);
                }
                if (Array.isArray(uData.photos) && uData.photos.includes(url)) {
                    updates.photos = arrayRemove(url);
                }
                if (uData.videoUrl === url) {
                    updates.videoUrl = null;
                }
                if (uData.profileVoiceUrl === url) {
                    updates.profileVoiceUrl = null;
                }
                if (Object.keys(updates).length > 0) {
                    await updateDoc(userRef, updates);
                    deletedAny = true;
                }
            }
        }

        return deletedAny;
    },
};
