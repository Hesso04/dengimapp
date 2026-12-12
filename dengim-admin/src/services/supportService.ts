import {
    collection,
    getDocs,
    doc,
    getDoc,
    query,
    where,
    orderBy,
    limit,
    getCountFromServer,
    updateDoc,
    arrayUnion,
    Timestamp,
} from "firebase/firestore";
import { db } from "@/lib/firebase";

export interface TicketMessage {
    id: string;
    senderId: string;
    senderName: string;
    senderType: "admin" | "user";
    content: string;
    createdAt: any;
}

export interface SupportTicket {
    id: string;
    userId: string;
    userName: string;
    userEmail: string;
    subject: string;
    category: string;
    status: "open" | "in_progress" | "resolved" | "closed";
    messages: TicketMessage[];
    createdAt: any;
    updatedAt: any;
}

export const SupportService = {
    getTickets: async (status: string = "all") => {
        try {
            const baseColl = collection(db, "support_tickets");
            const q =
                status === "all"
                    ? query(baseColl, orderBy("createdAt", "desc"), limit(50))
                    : query(baseColl, where("status", "==", status), orderBy("createdAt", "desc"), limit(50));
            const snapshot = await getDocs(q);
            return snapshot.docs.map((d) => ({ id: d.id, ...d.data() })) as SupportTicket[];
        } catch (error) {
            console.error("Fetch tickets error:", error);
            // Fallback without composite index if needed
            try {
                const snap = await getDocs(query(collection(db, "support_tickets"), limit(50)));
                const items = snap.docs.map((d) => ({ id: d.id, ...d.data() })) as SupportTicket[];
                return status === "all" ? items : items.filter((t) => t.status === status);
            } catch {
                return [];
            }
        }
    },

    getTicketCounts: async () => {
        try {
            const coll = collection(db, "support_tickets");
            const [openSnap, progSnap, resolvedSnap] = await Promise.allSettled([
                getCountFromServer(query(coll, where("status", "==", "open"))),
                getCountFromServer(query(coll, where("status", "==", "in_progress"))),
                getCountFromServer(query(coll, where("status", "==", "resolved"))),
            ]);
            const c = (r: PromiseSettledResult<any>) => (r.status === "fulfilled" ? r.value.data().count : 0);
            return {
                open: c(openSnap),
                inProgress: c(progSnap),
                resolved: c(resolvedSnap),
            };
        } catch {
            return { open: 0, inProgress: 0, resolved: 0 };
        }
    },

    getTicketById: async (id: string): Promise<SupportTicket | null> => {
        try {
            const docSnap = await getDoc(doc(db, "support_tickets", id));
            if (docSnap.exists()) {
                return { id: docSnap.id, ...docSnap.data() } as SupportTicket;
            }
            return null;
        } catch (error) {
            console.error("Get ticket error:", error);
            return null;
        }
    },

    addMessage: async (ticketId: string, message: Omit<TicketMessage, "id" | "createdAt">) => {
        try {
            const ticketRef = doc(db, "support_tickets", ticketId);
            const newMessage: TicketMessage = {
                ...message,
                id: Math.random().toString(36).substring(2, 10),
                createdAt: Timestamp.now(),
            };

            await updateDoc(ticketRef, {
                messages: arrayUnion(newMessage),
                updatedAt: Timestamp.now(),
                status: message.senderType === "admin" ? "in_progress" : "open",
            });
            return true;
        } catch (error) {
            console.error("Add message error:", error);
            return false;
        }
    },

    updateStatus: async (id: string, status: string) => {
        try {
            await updateDoc(doc(db, "support_tickets", id), {
                status,
                updatedAt: Timestamp.now(),
            });
            return true;
        } catch (error) {
            console.error("Update status error:", error);
            return false;
        }
    },
};
