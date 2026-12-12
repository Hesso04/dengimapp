import {
    collection,
    getCountFromServer,
    query,
    where,
    getDocs,
    orderBy,
    limit,
    Timestamp,
} from "firebase/firestore";
import { db } from "@/lib/firebase";
import { DashboardStats, ChartDataPoint, GenderDistribution } from "@/types";
import { PremiumService } from "./premiumService";

export const AnalyticsService = {
    getSystemCounts: async () => {
        try {
            const [reportsSnap, msgReportsSnap, storyReportsSnap, verificationsSnap, ticketsSnap, deletionSnap] =
                await Promise.allSettled([
                    getCountFromServer(query(collection(db, "reports"), where("status", "==", "pending"))),
                    getCountFromServer(query(collection(db, "message_reports"), where("status", "==", "pending"))),
                    getCountFromServer(query(collection(db, "story_reports"), where("status", "==", "pending"))),
                    getCountFromServer(query(collection(db, "verification_requests"), where("status", "==", "pending"))),
                    getCountFromServer(query(collection(db, "support_tickets"), where("status", "==", "open"))),
                    getCountFromServer(query(collection(db, "deletion_requests"), where("status", "==", "pending"))),
                ]);

            const getCount = (res: PromiseSettledResult<any>) =>
                res.status === "fulfilled" ? res.value.data().count : 0;

            return {
                reports: getCount(reportsSnap) + getCount(msgReportsSnap) + getCount(storyReportsSnap),
                moderation: getCount(verificationsSnap),
                support: getCount(ticketsSnap),
                deletions: getCount(deletionSnap),
            };
        } catch (error) {
            console.error("System counts error:", error);
            return { reports: 0, moderation: 0, support: 0, deletions: 0 };
        }
    },

    getDashboardStats: async (): Promise<DashboardStats> => {
        try {
            const usersColl = collection(db, "users");
            const matchesColl = collection(db, "matches");

            const now = new Date();
            const startOfToday = new Date(now.getFullYear(), now.getMonth(), now.getDate());
            const weekAgo = new Date(now.getTime() - 7 * 24 * 60 * 60 * 1000);
            const monthAgo = new Date(now.getTime() - 30 * 24 * 60 * 60 * 1000);

            const [
                totalSnap,
                premSnap,
                goldSnap,
                platSnap,
                matchSnap,
                repSnap,
                verifSnap,
                todaySnap,
                weekSnap,
                monthSnap,
                premConfig,
            ] = await Promise.allSettled([
                getCountFromServer(usersColl),
                getCountFromServer(query(usersColl, where("isPremium", "==", true))),
                getCountFromServer(query(usersColl, where("subscriptionTier", "==", "gold"))),
                getCountFromServer(query(usersColl, where("subscriptionTier", "==", "platinum"))),
                getCountFromServer(matchesColl),
                getCountFromServer(query(collection(db, "reports"), where("status", "==", "pending"))),
                getCountFromServer(query(collection(db, "verification_requests"), where("status", "==", "pending"))),
                getCountFromServer(query(usersColl, where("createdAt", ">=", Timestamp.fromDate(startOfToday)))),
                getCountFromServer(query(usersColl, where("createdAt", ">=", Timestamp.fromDate(weekAgo)))),
                getCountFromServer(query(usersColl, where("createdAt", ">=", Timestamp.fromDate(monthAgo)))),
                PremiumService.getConfig(),
            ]);

            const count = (r: PromiseSettledResult<any>) => (r.status === "fulfilled" ? r.value.data().count : 0);

            const totalUsers = count(totalSnap);
            const premiumUsers = count(premSnap);
            const goldCount = count(goldSnap);
            const platinumCount = count(platSnap);
            const goldPrice = premConfig.status === "fulfilled" ? premConfig.value.goldMonthlyPrice || 149.99 : 149.99;
            const platPrice = premConfig.status === "fulfilled" ? premConfig.value.platinumMonthlyPrice || 249.99 : 249.99;
            const mrrValue = Math.round(goldCount * goldPrice + platinumCount * platPrice);

            return {
                totalUsers,
                activeUsers: count(monthSnap) || totalUsers,
                premiumUsers,
                totalMatches: count(matchSnap),
                totalMessages: 0,
                pendingReports: count(repSnap),
                pendingVerifications: count(verifSnap),
                newUsersToday: count(todaySnap),
                newUsersThisWeek: count(weekSnap),
                newUsersThisMonth: count(monthSnap),
                mrr: mrrValue,
                arr: mrrValue * 12,
                churnRate: 0,
                conversionRate: totalUsers > 0 ? (premiumUsers / totalUsers) * 100 : 0,
            };
        } catch (error) {
            console.error("Dashboard Stats Error:", error);
            return {
                totalUsers: 0,
                activeUsers: 0,
                premiumUsers: 0,
                totalMatches: 0,
                totalMessages: 0,
                pendingReports: 0,
                pendingVerifications: 0,
                newUsersToday: 0,
                newUsersThisWeek: 0,
                newUsersThisMonth: 0,
                mrr: 0,
                arr: 0,
                churnRate: 0,
                conversionRate: 0,
            };
        }
    },

    getUserGrowth: async (daysCount: number = 7): Promise<ChartDataPoint[]> => {
        try {
            const days = ["Paz", "Pzt", "Sal", "Çar", "Per", "Cum", "Cmt"];
            const result: ChartDataPoint[] = [];
            const startDate = new Date();
            startDate.setDate(startDate.getDate() - (daysCount - 1));
            startDate.setHours(0, 0, 0, 0);

            const usersSnap = await getDocs(
                query(
                    collection(db, "users"),
                    where("createdAt", ">=", Timestamp.fromDate(startDate)),
                    orderBy("createdAt", "desc"),
                    limit(500)
                )
            );
            const users = usersSnap.docs.map((d) => d.data());

            for (let i = daysCount - 1; i >= 0; i--) {
                const date = new Date();
                date.setDate(date.getDate() - i);
                date.setHours(0, 0, 0, 0);

                const nextDate = new Date(date);
                nextDate.setDate(date.getDate() + 1);

                const count = users.filter((u) => {
                    if (!u.createdAt) return false;
                    const uDate = u.createdAt.toDate ? u.createdAt.toDate() : new Date(u.createdAt);
                    return uDate >= date && uDate < nextDate;
                }).length;

                result.push({
                    date: daysCount > 7 ? `${date.getDate()}/${date.getMonth() + 1}` : days[date.getDay()],
                    value: count,
                });
            }
            return result;
        } catch (e) {
            console.error("getUserGrowth error:", e);
            return [
                { date: "Pzt", value: 0 },
                { date: "Sal", value: 0 },
                { date: "Çar", value: 0 },
                { date: "Per", value: 0 },
                { date: "Cum", value: 0 },
                { date: "Cmt", value: 0 },
                { date: "Paz", value: 0 },
            ];
        }
    },

    getGenderDistribution: async (): Promise<GenderDistribution> => {
        try {
            const [maleSnap, erkekSnap, femaleSnap, kadinSnap] = await Promise.allSettled([
                getCountFromServer(query(collection(db, "users"), where("gender", "==", "male"))),
                getCountFromServer(query(collection(db, "users"), where("gender", "==", "Erkek"))),
                getCountFromServer(query(collection(db, "users"), where("gender", "==", "female"))),
                getCountFromServer(query(collection(db, "users"), where("gender", "==", "Kadın"))),
            ]);

            const c = (r: PromiseSettledResult<any>) => (r.status === "fulfilled" ? r.value.data().count : 0);
            return {
                male: c(maleSnap) + c(erkekSnap),
                female: c(femaleSnap) + c(kadinSnap),
                other: 0,
            };
        } catch {
            return { male: 0, female: 0, other: 0 };
        }
    },

    getOnlineUserStats: async () => {
        try {
            const fiveMinutesAgo = new Date(Date.now() - 5 * 60 * 1000);
            const [onlineCountSnap, recentSnap] = await Promise.allSettled([
                getCountFromServer(
                    query(collection(db, "users"), where("lastActive", ">=", Timestamp.fromDate(fiveMinutesAgo)))
                ),
                getDocs(query(collection(db, "users"), orderBy("lastActive", "desc"), limit(6))),
            ]);

            const onlineNow = onlineCountSnap.status === "fulfilled" ? onlineCountSnap.value.data().count : 0;
            const recentlyActive =
                recentSnap.status === "fulfilled"
                    ? recentSnap.value.docs.map((docSnap) => {
                          const data = docSnap.data();
                          const lastActiveDate = data.lastActive?.toDate
                              ? data.lastActive.toDate()
                              : new Date(data.lastActive || Date.now());
                          return {
                              id: docSnap.id,
                              name: data.name || data.fullName || "Kullanıcı",
                              email: data.email || "",
                              photos: data.photoUrls || data.photos || [],
                              lastActive: lastActiveDate,
                              createdAt: data.createdAt?.toDate ? data.createdAt.toDate() : new Date(),
                              status: data.isBanned ? "banned" : "active",
                              isPremium: Boolean(data.isPremium),
                              isOnline: Boolean(data.isOnline) || lastActiveDate >= fiveMinutesAgo,
                          } as any;
                      })
                    : [];

            return { onlineNow, recentlyActive };
        } catch (e) {
            console.error("GetOnlineUserStats error:", e);
            return { onlineNow: 0, recentlyActive: [] };
        }
    },
};
