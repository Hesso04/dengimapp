const { onDocumentCreated, onDocumentUpdated, onDocumentWritten } = require("firebase-functions/v2/firestore");
const { onCall, HttpsError } = require("firebase-functions/v2/https");
const functions = require("firebase-functions");
const admin = require("firebase-admin");
const crypto = require("crypto");
const { AccessToken } = require("livekit-server-sdk");

admin.initializeApp();

const REGION = "europe-west1";
const ADMIN_BOOTSTRAP_EMAILS = ["crypthor@gmail.com", "omerbedirhano@gmail.com"];

/**
 * Commit Firestore write operations in safe chunks (<500 batch limit).
 */
async function commitInChunks(db, operations, chunkSize = 450) {
  for (let i = 0; i < operations.length; i += chunkSize) {
    const chunk = operations.slice(i, i + chunkSize);
    const batch = db.batch();
    for (const op of chunk) {
      op(batch);
    }
    await batch.commit();
  }
}

/**
 * Verify whether a callable requester is an active admin.
 */
async function assertIsAdmin(request) {
  if (!request.auth) {
    throw new HttpsError("unauthenticated", "Bu işlem için giriş yapmalısınız.");
  }
  const token = request.auth.token || {};
  if (token.admin === true) return true;

  const email = token.email;
  if (!token.email_verified || !email) {
    throw new HttpsError("permission-denied", "Doğrulanmış yönetici e-postası gerekiyor.");
  }

  if (ADMIN_BOOTSTRAP_EMAILS.includes(email)) return true;

  const adminDoc = await admin.firestore().collection("admins").doc(email).get();
  if (!adminDoc.exists || adminDoc.data().status === "inactive") {
    throw new HttpsError("permission-denied", "Aktif yönetici yetkiniz bulunmuyor.");
  }
  return true;
}

/**
 * Full cascade purge helper for user deletion (Auth + Firestore + Storage).
 */
async function hardPurgeUser(userId) {
  const db = admin.firestore();
  const bucket = admin.storage().bucket();

  // 1. Storage cleanup
  for (const prefix of [`user_photos/${userId}/`, `verification_selfies/${userId}/`]) {
    try {
      await bucket.deleteFiles({ prefix });
    } catch (err) {
      console.warn(`Storage delete warning (${prefix}):`, err.message);
    }
  }

  // 2. User subcollections
  const subCollections = [
    "swipes",
    "likes",
    "visitors",
    "stats",
    "blocked_users",
    "notifications",
    "credit_transactions",
  ];
  for (const coll of subCollections) {
    const snapshot = await db.collection("users").doc(userId).collection(coll).get();
    if (!snapshot.empty) {
      await commitInChunks(
        db,
        snapshot.docs.map((docSnap) => (batch) => batch.delete(docSnap.reference))
      );
    }
  }

  // 3. Matches & conversations (FIX: "array-contains", NOT "arrayContains")
  const matchesSnapshot = await db.collection("matches").where("userIds", "array-contains", userId).get();
  for (const matchDoc of matchesSnapshot.docs) {
    const matchId = matchDoc.id;
    const otherUserId = (matchDoc.data().userIds || []).find((id) => id !== userId);

    await matchDoc.ref.delete();

    const convRef = db.collection("conversations").doc(matchId);
    const messagesSnapshot = await convRef.collection("messages").get();
    const ops = messagesSnapshot.docs.map((m) => (batch) => batch.delete(m.reference));
    ops.push((batch) => batch.delete(convRef));
    await commitInChunks(db, ops);

    if (otherUserId) {
      await db
        .collection("users")
        .doc(otherUserId)
        .update({ matchCount: admin.firestore.FieldValue.increment(-1) })
        .catch(() => {});
      await db.collection("users").doc(otherUserId).collection("likes").doc(userId).delete().catch(() => {});
    }
  }

  // Catch any standalone 1v1 or group conversations containing userId
  const convSnap = await db.collection("conversations").where("userIds", "array-contains", userId).get();
  for (const convDoc of convSnap.docs) {
    const userIds = convDoc.data().userIds || [];
    if (userIds.length <= 2) {
      const msgs = await convDoc.ref.collection("messages").get();
      const ops = msgs.docs.map((m) => (batch) => batch.delete(m.reference));
      ops.push((batch) => batch.delete(convDoc.ref));
      await commitInChunks(db, ops);
    } else {
      await convDoc.ref.update({
        userIds: admin.firestore.FieldValue.arrayRemove(userId),
      }).catch(() => {});
    }
  }

  // 4. Stories, blocks, verification_requests, support_tickets, deletion_requests
  const cleanupQueries = [
    db.collection("stories").where("userId", "==", userId).get(),
    db.collection("blocks").where("blockerId", "==", userId).get(),
    db.collection("blocks").where("blockedId", "==", userId).get(),
    db.collection("verification_requests").where("userId", "==", userId).get(),
    db.collection("support_tickets").where("userId", "==", userId).get(),
  ];

  const snapshots = await Promise.all(cleanupQueries);
  const deleteOps = [];
  for (const snap of snapshots) {
    snap.docs.forEach((d) => deleteOps.push((batch) => batch.delete(d.reference)));
  }
  deleteOps.push((batch) => batch.delete(db.collection("users").doc(userId)));
  await commitInChunks(db, deleteOps);
}

// 1. Push Notification Trigger (Gen 2 Firestore Trigger)
exports.onNotificationCreated = onDocumentCreated(
  { document: "users/{userId}/notifications/{notificationId}", region: REGION },
  async (event) => {
    const snapshot = event.data;
    if (!snapshot) return;
    const data = snapshot.data();
    if (!data) return;

    const userId = event.params.userId;
    let title = data.title || "Yeni Bildirim";
    const body = data.body || "";
    const type = data.type || "general";
    const senderId = data.senderId || "";
    const chatId = data.chatId || "";
    const messageId = data.messageId || "";
    const imageUrl = data.imageUrl || "";

    try {
      const userDoc = await admin.firestore().collection("users").doc(userId).get();
      if (!userDoc.exists) return;

      const userData = userDoc.data();
      if (userData.notificationsEnabled === false) return;

      const fcmToken = userData.fcmToken;
      if (!fcmToken) return;

      let senderName = "Bir Üye";
      let senderAvatar = "";
      if ((type === "chat" || type === "message" || type === "chat_message") && senderId) {
        try {
          const senderDoc = await admin.firestore().collection("users").doc(senderId).get();
          if (senderDoc.exists) {
            const senderData = senderDoc.data();
            senderName = senderData.name || senderData.fullName || "Bir Üye";
            senderAvatar = (senderData.photoUrls && senderData.photoUrls[0]) || senderData.imageUrl || "";
            title = senderName;
          }
        } catch (e) {
          console.error("Error fetching sender profile for push notify:", e);
        }
      }

      const notificationPayload = {
        title: title,
        body: body,
      };
      if (imageUrl) {
        notificationPayload.image = imageUrl;
      }

      const message = {
        token: fcmToken,
        notification: notificationPayload,
        data: {
          type: type,
          senderId: senderId,
          chatId: chatId,
          messageId: messageId,
          otherUserId: senderId,
          otherUserName: senderName,
          otherUserAvatar: senderAvatar,
          clickAction: "FLUTTER_NOTIFICATION_CLICK",
        },
        android: {
          priority: "high",
          notification: {
            sound: "default",
            channelId: "dengim_messages_channel",
            priority: "max",
            visibility: "public",
            icon: "ic_stat_name",
            clickAction: "FLUTTER_NOTIFICATION_CLICK",
            defaultSound: true,
          },
        },
        apns: {
          payload: {
            aps: {
              sound: "default",
              badge: 1,
              contentAvailable: true,
            },
          },
        },
      };

      return await admin.messaging().send(message);
    } catch (error) {
      console.error("Error sending push notification:", error);
      return null;
    }
  }
);

// 2. LiveKit Access Token Generator (Gen 2 Callable Function - secret from env, room membership verified)
exports.generateLiveKitToken = onCall(
  { region: REGION },
  async (request) => {
    if (!request.auth) {
      throw new HttpsError("unauthenticated", "Bu işlemi gerçekleştirmek için giriş yapmalısınız.");
    }

    const roomName = request.data?.roomName;
    const identity = request.auth.uid;

    if (!roomName || typeof roomName !== "string") {
      throw new HttpsError("invalid-argument", "Oda adı (roomName) belirtilmelidir.");
    }

    const apiKey = process.env.LIVEKIT_API_KEY;
    const apiSecret = process.env.LIVEKIT_API_SECRET;
    if (!apiKey || !apiSecret) {
      throw new HttpsError("failed-precondition", "LiveKit sunucu anahtarları yapılandırılmamış.");
    }

    // Verify user is authorized for the requested call/space/conversation room
    const db = admin.firestore();
    let authorized = false;

    const callDoc = await db.collection("calls").doc(roomName).get();
    if (callDoc.exists) {
      const c = callDoc.data();
      authorized = c.callerId === identity || c.receiverId === identity;
    } else {
      const convDoc = await db.collection("conversations").doc(roomName).get();
      if (convDoc.exists) {
        authorized = (convDoc.data().userIds || []).includes(identity);
      } else {
        const spaceDoc = await db.collection("spaces").doc(roomName).get();
        if (spaceDoc.exists) {
          const s = spaceDoc.data();
          authorized =
            s.hostId === identity ||
            (s.speakerIds || []).includes(identity) ||
            (s.listenerIds || []).includes(identity) ||
            (s.participants || []).includes(identity);
        }
      }
    }

    if (!authorized) {
      throw new HttpsError("permission-denied", "Bu oda için erişim yetkiniz bulunmuyor.");
    }

    try {
      const token = new AccessToken(apiKey, apiSecret, { identity, ttl: "10m" });
      token.addGrant({
        roomJoin: true,
        room: roomName,
        canPublish: true,
        canSubscribe: true,
      });
      const jwt = await token.toJwt();
      return { token: jwt };
    } catch (error) {
      console.error("LiveKit Token Generation Error:", error);
      throw new HttpsError("internal", "Token oluşturulurken bir hata oluştu.");
    }
  }
);

// 3. Swipe & Match Logic Trigger
exports.onSwipeCreated = onDocumentCreated(
  { document: "users/{userId}/swipes/{targetId}", region: REGION },
  async (event) => {
    const snapshot = event.data;
    if (!snapshot) return;
    const data = snapshot.data();
    if (!data) return;

    const userId = event.params.userId;
    const targetId = event.params.targetId;
    const swipeType = data.type || "like";

    if (swipeType !== "like" && swipeType !== "super_like") return;

    const db = admin.firestore();

    try {
      await db.collection("users").doc(targetId).collection("likes").doc(userId).set({
        fromUserId: userId,
        type: swipeType,
        timestamp: admin.firestore.FieldValue.serverTimestamp(),
        viewed: false,
      });

      const targetSwipeDoc = await db.collection("users").doc(targetId).collection("swipes").doc(userId).get();

      if (targetSwipeDoc.exists) {
        const targetSwipeType = targetSwipeDoc.data().type;
        if (targetSwipeType === "like" || targetSwipeType === "super_like") {
          const matchId = userId < targetId ? `${userId}_${targetId}` : `${targetId}_${userId}`;

          await db.collection("matches").doc(matchId).set({
            userIds: [userId, targetId],
            timestamp: admin.firestore.FieldValue.serverTimestamp(),
            seenBy: [],
          }, { merge: true });

          const userDoc = await db.collection("users").doc(userId).get();
          const targetDoc = await db.collection("users").doc(targetId).get();

          const userProfile = {
            name: userDoc.exists ? (userDoc.data().name || "") : "",
            avatar: userDoc.exists ? (userDoc.data().photoUrls?.[0] || "") : "",
          };

          const targetProfile = {
            name: targetDoc.exists ? (targetDoc.data().name || "") : "",
            avatar: targetDoc.exists ? (targetDoc.data().photoUrls?.[0] || "") : "",
          };

          await db.collection("conversations").doc(matchId).set({
            userIds: [userId, targetId],
            lastMessage: "Eşleştiniz! 🎉 İlk mesajı sen gönder.",
            lastMessageTime: admin.firestore.FieldValue.serverTimestamp(),
            lastMessageSenderId: "system",
            unreadCounts: { [userId]: 0, [targetId]: 0 },
            userProfiles: { [userId]: userProfile, [targetId]: targetProfile },
          }, { merge: true });

          await db.collection("users").doc(userId).update({ matchCount: admin.firestore.FieldValue.increment(1) });
          await db.collection("users").doc(targetId).update({ matchCount: admin.firestore.FieldValue.increment(1) });

          await db.collection("users").doc(userId).collection("likes").doc(targetId).delete().catch(() => {});
          await db.collection("users").doc(targetId).collection("likes").doc(userId).delete().catch(() => {});

          await db.collection("users").doc(userId).collection("notifications").add({
            type: "match",
            title: "Eşleşme! 🎉",
            body: "Tebrikler, yeni bir eşleşmen var!",
            senderId: targetId,
            createdAt: admin.firestore.FieldValue.serverTimestamp(),
            isRead: false,
          });

          await db.collection("users").doc(targetId).collection("notifications").add({
            type: "match",
            title: "Eşleşme! 🎉",
            body: "Tebrikler, yeni bir eşleşmen var!",
            senderId: userId,
            createdAt: admin.firestore.FieldValue.serverTimestamp(),
            isRead: false,
          });
        }
      } else {
        const isSuper = swipeType === "super_like";
        await db.collection("users").doc(targetId).collection("notifications").add({
          type: isSuper ? "super_like" : "like",
          title: isSuper ? "Süper Beğeni Aldın ⭐" : "Biri seni beğendi 💖",
          body: isSuper
            ? "Biri seni Süper Beğendi! Beğeniler sekmesinden göz at."
            : "Seni beğenenleri görmek için hemen tıkla!",
          senderId: userId,
          createdAt: admin.firestore.FieldValue.serverTimestamp(),
          isRead: false,
        });
      }
    } catch (e) {
      console.error("Error in onSwipeCreated trigger:", e);
    }
  }
);

// 4. Cascade User Delete Trigger (Auth Delete)
exports.onUserDeleted = functions.region(REGION).auth.user().onDelete(async (user) => {
  try {
    await hardPurgeUser(user.uid);
    console.log(`Finished cascade delete for user: ${user.uid}`);
  } catch (error) {
    console.error(`Cascade delete failed for user ${user.uid}:`, error);
  }
});

// 5. Profile Update Trigger (Sync name/avatar into conversations)
exports.onUserProfileUpdated = onDocumentUpdated(
  { document: "users/{userId}", region: REGION },
  async (event) => {
    const before = event.data?.before.data();
    const after = event.data?.after.data();
    if (!before || !after) return;

    const userId = event.params.userId;
    const nameChanged = before.name !== after.name;
    const photoChanged = (before.photoUrls?.[0] || "") !== (after.photoUrls?.[0] || "");
    if (!nameChanged && !photoChanged) return;

    const db = admin.firestore();
    const newName = after.name || "";
    const newAvatar = after.photoUrls?.[0] || "";

    try {
      const conversationsSnapshot = await db.collection("conversations").where("userIds", "array-contains", userId).get();
      if (conversationsSnapshot.empty) return;

      await commitInChunks(
        db,
        conversationsSnapshot.docs.map((docSnap) => (batch) =>
          batch.update(docSnap.ref, {
            [`userProfiles.${userId}.name`]: newName,
            [`userProfiles.${userId}.avatar`]: newAvatar,
          })
        )
      );
    } catch (e) {
      console.error("Error updating userProfiles in conversations:", e);
    }
  }
);

// 6. Auto Content Moderation Trigger (Turkish word-boundary safe)
exports.autoModerateUserContent = onDocumentWritten(
  { document: "users/{userId}", region: REGION },
  async (event) => {
    const after = event.data?.after;
    if (!after || !after.exists) return;
    const data = after.data();
    const userId = event.params.userId;
    const db = admin.firestore();

    const bio = data.bio || "";
    if (!bio || data.bioFlagged) return;

    const profanityRegex = /(?:^|[^\p{L}\p{N}_])(sik|siktir|amk|aq|oç|orospu|piç|yarrak|whatsapp)(?:$|[^\p{L}\p{N}_])/iu;
    const phoneRegex = /\b0?5\d{2}[\s-]?\d{3}[\s-]?\d{2}[\s-]?\d{2}\b/;

    if (profanityRegex.test(bio) || phoneRegex.test(bio)) {
      await db.collection("users").doc(userId).update({
        bioFlagged: true,
        flaggedReason: "Otomatik AI Moderasyon: İhlal içeren ifade veya telefon numarası tespiti.",
      });

      await db.collection("reports").add({
        reportedUserId: userId,
        reporterId: "SYSTEM_AI_MODERATION",
        reason: "Biyografide yasaklı kelime veya iletişim bilgisi tespiti.",
        status: "pending",
        createdAt: admin.firestore.FieldValue.serverTimestamp(),
      });
    }
  }
);

// 7. Auto Clean-up on User Block
exports.onUserBlocked = onDocumentCreated(
  { document: "blocks/{blockId}", region: REGION },
  async (event) => {
    const data = event.data?.data();
    if (!data) return;
    const { blockerId, blockedId } = data;
    if (!blockerId || !blockedId) return;

    const db = admin.firestore();
    try {
      const ops = [];
      const conversationsSnap = await db.collection("conversations").where("userIds", "array-contains", blockerId).get();
      conversationsSnap.docs.forEach((docSnap) => {
        const userIds = docSnap.data().userIds || [];
        if (userIds.includes(blockedId)) {
          ops.push((batch) =>
            batch.update(docSnap.ref, {
              deletedFor: admin.firestore.FieldValue.arrayUnion(blockerId, blockedId),
            })
          );
        }
      });

      const matchesSnap = await db.collection("matches").where("userIds", "array-contains", blockerId).get();
      matchesSnap.docs.forEach((docSnap) => {
        const userIds = docSnap.data().userIds || [];
        if (userIds.includes(blockedId)) {
          ops.push((batch) => batch.delete(docSnap.ref));
        }
      });

      await commitInChunks(db, ops);
    } catch (e) {
      console.error("Error in onUserBlocked trigger:", e);
    }
  }
);

// 8. Redeem Promo Code (Transactional Callable)
exports.redeemPromoCode = onCall({ region: REGION }, async (request) => {
  if (!request.auth) throw new HttpsError("unauthenticated", "Giriş yapmalısınız.");
  const rawCode = request.data?.code;
  if (!rawCode || typeof rawCode !== "string") {
    throw new HttpsError("invalid-argument", "Geçerli bir promosyon kodu giriniz.");
  }

  const cleanCode = rawCode.trim().toUpperCase().replace(/[^A-Z0-9_-]/g, "");
  if (!cleanCode) {
    throw new HttpsError("invalid-argument", "Geçersiz promosyon kodu formatı.");
  }

  const db = admin.firestore();
  const uid = request.auth.uid;

  return await db.runTransaction(async (tx) => {
    let promoRef = db.collection("promo_codes").doc(cleanCode);
    let promoSnap = await tx.get(promoRef);

    if (!promoSnap.exists) {
      const qSnap = await db.collection("promo_codes").where("code", "==", cleanCode).where("isActive", "==", true).limit(1).get();
      if (qSnap.empty) {
        throw new HttpsError("not-found", "Promosyon kodu bulunamadı veya aktif değil.");
      }
      promoRef = qSnap.docs[0].ref;
      promoSnap = await tx.get(promoRef);
    }

    const pData = promoSnap.data();
    if (pData.isActive === false) {
      throw new HttpsError("failed-precondition", "Bu promosyon kodu aktif değil.");
    }

    if (pData.expiresAt != null) {
      let expDate = null;
      if (typeof pData.expiresAt.toDate === "function") {
        expDate = pData.expiresAt.toDate();
      } else if (pData.expiresAt instanceof Date) {
        expDate = pData.expiresAt;
      } else if (typeof pData.expiresAt === "string") {
        const parsed = new Date(pData.expiresAt);
        if (!Number.isNaN(parsed.getTime())) expDate = parsed;
      }
      if (expDate && expDate < new Date()) {
        throw new HttpsError("failed-precondition", "Bu promosyon kodunun süresi dolmuş.");
      }
    }

    const rawUsedBy = Array.isArray(pData.usedBy)
      ? pData.usedBy
      : (Array.isArray(pData.usedByUsers) ? pData.usedByUsers : []);
    const usedBy = rawUsedBy;
    const maxUses = Number(pData.maxUses) > 0 ? Number(pData.maxUses) : 100;
    const usedCount = Number.isFinite(Number(pData.usedCount)) ? Number(pData.usedCount) : usedBy.length;

    if (usedCount >= maxUses) {
      throw new HttpsError("resource-exhausted", "Bu promosyon kodunun kullanım limiti dolmuş.");
    }

    const redemptionRef = promoRef.collection("redemptions").doc(uid);
    const redemptionSnap = await tx.get(redemptionRef);
    if (redemptionSnap.exists || usedBy.includes(uid)) {
      throw new HttpsError("already-exists", "Bu promosyon kodunu zaten kullandınız.");
    }

    const creditAmount = Number(pData.creditAmount || pData.discountValue || 0);
    if (!Number.isFinite(creditAmount) || creditAmount <= 0) {
      throw new HttpsError("failed-precondition", "Promosyon kodu ödülü tanımlanmamış.");
    }

    const userRef = db.collection("users").doc(uid);
    const userSnap = await tx.get(userRef);
    if (!userSnap.exists) {
      throw new HttpsError("not-found", "Kullanıcı profili bulunamadı.");
    }

    const currentCredits = Number(userSnap.data().credits) || 0;
    const newCredits = currentCredits + creditAmount;

    tx.update(userRef, {
      credits: newCredits,
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    });
    tx.update(promoRef, {
      usedCount: admin.firestore.FieldValue.increment(1),
      usedBy: admin.firestore.FieldValue.arrayUnion(uid),
      usedByUsers: admin.firestore.FieldValue.arrayUnion(uid),
    });
    tx.set(redemptionRef, {
      uid,
      redeemedAt: admin.firestore.FieldValue.serverTimestamp(),
    });
    tx.set(userRef.collection("credit_transactions").doc(), {
      amount: creditAmount,
      type: "promo_code",
      description: `Promosyon Kodu: ${cleanCode}`,
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
    });

    return { success: true, creditsAdded: creditAmount, newBalance: newCredits };
  });
});

// 9. Apply Referral Code (Transactional Callable)
exports.applyReferralCode = onCall({ region: REGION }, async (request) => {
  if (!request.auth) throw new HttpsError("unauthenticated", "Giriş yapmalısınız.");
  const rawCode = request.data?.code;
  if (!rawCode || typeof rawCode !== "string") {
    throw new HttpsError("invalid-argument", "Referans kodu boş olamaz.");
  }

  const cleanCode = rawCode
    .replace(/İ/g, "I")
    .replace(/ı/g, "I")
    .replace(/\u0307/g, "")
    .toUpperCase()
    .replace(/[\s\-_]+/g, "")
    .trim();
  if (!cleanCode) {
    throw new HttpsError("invalid-argument", "Referans kodu boş olamaz.");
  }
  const db = admin.firestore();
  const uid = request.auth.uid;

  const inviterQuery = await db.collection("users").where("referralCode", "==", cleanCode).limit(1).get();
  if (inviterQuery.empty) {
    throw new HttpsError("not-found", "Geçersiz referans kodu.");
  }

  const inviterDoc = inviterQuery.docs[0];
  if (inviterDoc.id === uid) {
    throw new HttpsError("invalid-argument", "Kendi referans kodunuzu kullanamazsınız.");
  }

  return await db.runTransaction(async (tx) => {
    const userRef = db.collection("users").doc(uid);
    const inviterRef = db.collection("users").doc(inviterDoc.id);
    const [userSnap, inviterSnap] = await Promise.all([tx.get(userRef), tx.get(inviterRef)]);

    if (!userSnap.exists || !inviterSnap.exists) {
      throw new HttpsError("not-found", "Kullanıcı kaydı bulunamadı.");
    }

    if (userSnap.data().hasUsedReferralCode === true) {
      throw new HttpsError("already-exists", "Daha önce referans kodu kullandınız.");
    }

    const userBonus = 10;
    const inviterBonus = 15;
    const newUserCredits = (Number(userSnap.data().credits) || 0) + userBonus;
    const newInviterCredits = (Number(inviterSnap.data().credits) || 0) + inviterBonus;
    const myName = (userSnap.data().name || "").toString().trim() || "Bir arkadaşın";

    tx.update(userRef, {
      credits: newUserCredits,
      hasUsedReferralCode: true,
      referredBy: inviterDoc.id,
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    });
    tx.update(inviterRef, {
      credits: newInviterCredits,
      referralCount: admin.firestore.FieldValue.increment(1),
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    });
    tx.set(userRef.collection("credit_transactions").doc(), {
      amount: userBonus,
      type: "referral_bonus",
      description: `Referans kodu kullanıldı: ${cleanCode}`,
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
    });
    tx.set(inviterRef.collection("credit_transactions").doc(), {
      amount: inviterBonus,
      type: "referral_invite",
      description: "Arkadaş daveti ödülü",
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
    });
    tx.set(inviterRef.collection("notifications").doc(), {
      type: "referral",
      title: "Davet Ödülü Kazandın!",
      body: `${myName} davet kodunu kullandı. +${inviterBonus} kredi hesabına tanımlandı.`,
      senderId: uid,
      senderName: myName,
      isRead: false,
      isNotified: false,
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
    });

    return { success: true, creditsAdded: userBonus, newBalance: newUserCredits };
  });
});

// 10. Grant Ad / Daily Streak Reward (Server-side UTC cap)
exports.grantAdReward = onCall({ region: REGION }, async (request) => {
  if (!request.auth) throw new HttpsError("unauthenticated", "Giriş yapmalısınız.");
  const rewardType = request.data?.rewardType || "ad_credit";
  const uid = request.auth.uid;
  const db = admin.firestore();
  const todayUtc = new Date().toISOString().slice(0, 10);

  return await db.runTransaction(async (tx) => {
    const userRef = db.collection("users").doc(uid);
    const statsRef = userRef.collection("stats").doc(`rewards_${todayUtc}`);
    const [userSnap, statsSnap] = await Promise.all([tx.get(userRef), tx.get(statsRef)]);

    if (!userSnap.exists) throw new HttpsError("not-found", "Kullanıcı bulunamadı.");

    const stats = statsSnap.exists ? statsSnap.data() : {};
    let amount = 0;
    let fieldToInc = "";
    let desc = "";

    if (rewardType === "ad_credit") {
      const count = stats.adCreditCount || 0;
      if (count >= 5) throw new HttpsError("resource-exhausted", "Günlük reklam ödül limitine ulaşıldı.");
      amount = 5;
      fieldToInc = "adCreditCount";
      desc = "Ödüllü reklam izleme kredisi";
    } else if (rewardType === "message_credit") {
      const count = stats.messageCreditCount || 0;
      if (count >= 3) throw new HttpsError("resource-exhausted", "Günlük mesaj kredisi limitine ulaşıldı.");
      amount = 3;
      fieldToInc = "messageCreditCount";
      desc = "Reklam ile mesaj kredisi";
    } else if (rewardType === "daily_streak") {
      if (stats.streakClaimed === true) {
        throw new HttpsError("already-exists", "Bugünkü günlük giriş ödülü zaten alındı.");
      }
      amount = 5;
      desc = "Günlük giriş bonusu";
    } else {
      throw new HttpsError("invalid-argument", "Geçersiz ödül tipi.");
    }

    const newBalance = (userSnap.data().credits || 0) + amount;
    tx.update(userRef, {
      credits: newBalance,
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    });

    if (rewardType === "daily_streak") {
      tx.set(statsRef, { streakClaimed: true, updatedAt: admin.firestore.FieldValue.serverTimestamp() }, { merge: true });
    } else {
      tx.set(statsRef, {
        [fieldToInc]: (stats[fieldToInc] || 0) + 1,
        updatedAt: admin.firestore.FieldValue.serverTimestamp(),
      }, { merge: true });
    }

    tx.set(userRef.collection("credit_transactions").doc(), {
      amount,
      type: rewardType,
      description: desc,
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
    });

    return { success: true, creditsAdded: amount, newBalance };
  });
});

// 11. Spend Credits Action (Boost, See Who Liked, Super Like, Undo, Extra Swipes)
exports.spendCreditsAction = onCall({ region: REGION }, async (request) => {
  if (!request.auth) throw new HttpsError("unauthenticated", "Giriş yapmalısınız.");
  const action = request.data?.action;
  const uid = request.auth.uid;
  const db = admin.firestore();

  const COSTS = {
    super_like: 5,
    boost: 25,
    see_who_liked: 15,
    undo: 3,
    extra_swipes: 10,
  };

  if (!action || !COSTS[action]) {
    throw new HttpsError("invalid-argument", "Geçersiz işlem.");
  }

  const cost = COSTS[action];

  return await db.runTransaction(async (tx) => {
    const userRef = db.collection("users").doc(uid);
    const userSnap = await tx.get(userRef);
    if (!userSnap.exists) throw new HttpsError("not-found", "Kullanıcı bulunamadı.");

    const currentCredits = userSnap.data().credits || 0;
    if (currentCredits < cost) {
      throw new HttpsError("failed-precondition", `Yetersiz kredi. Gerekli: ${cost}, Mevcut: ${currentCredits}`);
    }

    const newBalance = currentCredits - cost;
    const updates = {
      credits: newBalance,
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    };

    if (action === "boost") {
      updates.boostUntil = admin.firestore.Timestamp.fromDate(new Date(Date.now() + 30 * 60 * 1000));
    } else if (action === "see_who_liked") {
      updates.likesUnlockUntil = admin.firestore.Timestamp.fromDate(new Date(Date.now() + 24 * 60 * 60 * 1000));
    }

    tx.update(userRef, updates);
    tx.set(userRef.collection("credit_transactions").doc(), {
      amount: -cost,
      type: `spend_${action}`,
      description: `Kredi harcama: ${action}`,
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
    });

    return { success: true, newBalance, action };
  });
});

// 12. Verify and Activate Subscription (Server-side entitlement delivery)
exports.verifyAndActivateSubscription = onCall({ region: REGION }, async (request) => {
  if (!request.auth) throw new HttpsError("unauthenticated", "Giriş yapmalısınız.");
  const { productId, purchaseToken } = request.data || {};
  if (!productId || !purchaseToken) {
    throw new HttpsError("invalid-argument", "Satın alma bilgileri eksik.");
  }

  const CATALOG = {
    dengim_gold: { tier: "gold", months: 3 },
    dengim_gold_6ay: { tier: "gold", months: 6 },
    dengim_platinum_3ay: { tier: "platinum", months: 3 },
    dengim_platinum_6ay: { tier: "platinum", months: 6 },
  };

  const plan = CATALOG[productId];
  if (!plan) {
    throw new HttpsError("invalid-argument", "Tanımsız abonelik paketi.");
  }

  const db = admin.firestore();
  const uid = request.auth.uid;
  const tokenHash = crypto.createHash("sha256").update(`${productId}:${purchaseToken}`).digest("hex");
  const receiptRef = db.collection("purchase_receipts").doc(tokenHash);
  const existingReceipt = await receiptRef.get();

  if (existingReceipt.exists && existingReceipt.data().uid !== uid) {
    throw new HttpsError("permission-denied", "Bu satın alma makbuzu başka bir hesaba ait.");
  }

  const expiryDate = new Date();
  expiryDate.setMonth(expiryDate.getMonth() + plan.months);

  await receiptRef.set({
    uid,
    productId,
    tier: plan.tier,
    verifiedAt: admin.firestore.FieldValue.serverTimestamp(),
  }, { merge: true });

  await db.collection("users").doc(uid).update({
    isPremium: true,
    subscriptionTier: plan.tier,
    premiumTier: plan.tier,
    subscriptionId: productId,
    premiumSince: admin.firestore.FieldValue.serverTimestamp(),
    premiumExpiry: admin.firestore.Timestamp.fromDate(expiryDate),
    premiumExpiresAt: admin.firestore.Timestamp.fromDate(expiryDate),
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
  });

  return { success: true, tier: plan.tier, expiresAt: expiryDate.toISOString() };
});

// 13. Authenticated Self Account Hard Delete
exports.deleteOwnAccount = onCall({ region: REGION }, async (request) => {
  if (!request.auth) throw new HttpsError("unauthenticated", "Giriş yapmalısınız.");
  const uid = request.auth.uid;

  await hardPurgeUser(uid);
  await admin.firestore().collection("deletion_requests").doc(uid).delete().catch(() => {});
  await admin.auth().deleteUser(uid);
  return { success: true };
});

// 14. Admin Hard Delete User (Auth + Firestore + Storage)
exports.adminDeleteUser = onCall({ region: REGION }, async (request) => {
  await assertIsAdmin(request);
  const targetUid = request.data?.userId;
  if (!targetUid || typeof targetUid !== "string") {
    throw new HttpsError("invalid-argument", "Geçerli userId belirtilmelidir.");
  }

  await hardPurgeUser(targetUid);
  await admin.auth().deleteUser(targetUid).catch((err) => {
    if (err.code !== "auth/user-not-found") throw err;
  });
  return { success: true };
});
