'use client';

import React, { useState, useEffect, useCallback } from 'react';
import { Sidebar } from '@/components/layout/Sidebar';
import { Header } from '@/components/layout/Header';
import { BottomNav } from '@/components/layout/BottomNav';
import { Card, StatCard } from '@/components/ui/Card';
import { Button } from '@/components/ui/Button';
import { SupportService, type SupportTicket } from '@/services/supportService';
import { useAdminStore } from '@/store/adminStore';
import { cn, formatRelativeTime } from '@/lib/utils';
import { Timestamp } from 'firebase/firestore';

const STATUS_TABS = [
    { key: 'all', label: 'Tümü' },
    { key: 'open', label: 'Açık' },
    { key: 'in_progress', label: 'İşlemde' },
    { key: 'resolved', label: 'Çözüldü' },
    { key: 'closed', label: 'Kapalı' },
] as const;

export default function SupportPage() {
    const { currentAdmin } = useAdminStore();
    const [statusFilter, setStatusFilter] = useState<string>('all');
    const [tickets, setTickets] = useState<SupportTicket[]>([]);
    const [counts, setCounts] = useState({ open: 0, inProgress: 0, resolved: 0 });
    const [loading, setLoading] = useState(true);
    const [selectedTicket, setSelectedTicket] = useState<SupportTicket | null>(null);
    const [reply, setReply] = useState('');
    const [isSubmitting, setIsSubmitting] = useState(false);

    const fetchData = useCallback(async (filter: string = statusFilter) => {
        setLoading(true);
        const [data, countData] = await Promise.all([
            SupportService.getTickets(filter),
            SupportService.getTicketCounts(),
        ]);
        setTickets(data);
        setCounts(countData);
        setLoading(false);
    }, [statusFilter]);

    useEffect(() => {
        fetchData(statusFilter);
    }, [statusFilter, fetchData]);

    const handleSendReply = async () => {
        if (!selectedTicket || !reply.trim()) return;

        setIsSubmitting(true);
        const success = await SupportService.addMessage(selectedTicket.id, {
            senderId: currentAdmin?.id || 'admin',
            senderName: currentAdmin?.name || 'Destek Ekibi',
            senderType: 'admin',
            content: reply.trim(),
        });

        if (success) {
            setReply('');
            const updated = await SupportService.getTicketById(selectedTicket.id);
            setSelectedTicket(updated);
            fetchData(statusFilter);
        } else {
            alert('Yanıt gönderilemedi.');
        }
        setIsSubmitting(false);
    };

    const handleUpdateStatus = async (status: SupportTicket['status']) => {
        if (!selectedTicket) return;
        const success = await SupportService.updateStatus(selectedTicket.id, status);
        if (success) {
            const updated = await SupportService.getTicketById(selectedTicket.id);
            setSelectedTicket(updated);
            fetchData(statusFilter);
        }
    };

    return (
        <div className="flex min-h-screen bg-background-dark text-white">
            <Sidebar />
            <div className="flex-1 flex flex-col">
                <Header />
                <main className="flex-1 overflow-y-auto pb-24 md:pb-6 custom-scrollbar">
                    <div className="grid grid-cols-1 sm:grid-cols-3 gap-4 p-4 md:p-6">
                        <StatCard
                            title="Açık Talepler"
                            value={counts.open}
                            icon={<span className="material-symbols-outlined">confirmation_number</span>}
                            borderColor="border-l-amber-500"
                        />
                        <StatCard
                            title="İşlemdeki Talepler"
                            value={counts.inProgress}
                            icon={<span className="material-symbols-outlined">pending</span>}
                            borderColor="border-l-blue-500"
                        />
                        <StatCard
                            title="Çözülen Talepler"
                            value={counts.resolved}
                            icon={<span className="material-symbols-outlined">check_circle</span>}
                            borderColor="border-l-emerald-500"
                        />
                    </div>

                    <div className="flex border-b border-white/10 px-4 gap-4 overflow-x-auto">
                        {STATUS_TABS.map((t) => (
                            <button
                                key={t.key}
                                onClick={() => setStatusFilter(t.key)}
                                className={cn(
                                    'pb-3 pt-2 text-sm font-bold border-b-[3px] transition-colors whitespace-nowrap',
                                    statusFilter === t.key
                                        ? 'text-white border-primary'
                                        : 'text-white/50 border-transparent hover:text-white/70'
                                )}
                            >
                                {t.label}
                            </button>
                        ))}
                    </div>

                    <div className="p-4 md:p-6 grid grid-cols-1 lg:grid-cols-3 gap-6">
                        <div className="lg:col-span-1 space-y-3">
                            <h2 className="text-xl font-bold mb-2">Destek Talepleri</h2>
                            {loading ? (
                                <div className="flex justify-center py-20">
                                    <div className="h-10 w-10 border-4 border-primary border-t-transparent rounded-full animate-spin" />
                                </div>
                            ) : tickets.length > 0 ? (
                                tickets.map((ticket) => (
                                    <Card
                                        key={ticket.id}
                                        padding="sm"
                                        hover
                                        className={cn(
                                            selectedTicket?.id === ticket.id ? 'border-primary bg-primary/5' : 'border-white/5'
                                        )}
                                        onClick={() => setSelectedTicket(ticket)}
                                    >
                                        <div className="flex justify-between items-start mb-2">
                                            <span className="text-[10px] font-bold text-primary uppercase tracking-tighter">
                                                {ticket.category || 'genel'}
                                            </span>
                                            <span
                                                className={cn(
                                                    'text-[10px] px-1.5 py-0.5 rounded uppercase font-bold',
                                                    ticket.status === 'open'
                                                        ? 'bg-amber-500/20 text-amber-500'
                                                        : ticket.status === 'in_progress'
                                                          ? 'bg-blue-500/20 text-blue-400'
                                                          : 'bg-emerald-500/20 text-emerald-500'
                                                )}
                                            >
                                                {ticket.status}
                                            </span>
                                        </div>
                                        <h4 className="font-bold text-sm truncate">{ticket.subject}</h4>
                                        <p className="text-xs text-white/40 truncate">{ticket.userName || ticket.userEmail}</p>
                                    </Card>
                                ))
                            ) : (
                                <div className="text-center py-12 border border-dashed border-white/10 rounded-2xl opacity-40 italic text-sm">
                                    Bu filtrede destek talebi bulunamadı.
                                </div>
                            )}
                        </div>

                        <div className="lg:col-span-2">
                            {selectedTicket ? (
                                <Card padding="md" className="flex flex-col h-[600px]">
                                    <div className="flex justify-between items-start border-b border-white/5 pb-4 mb-4">
                                        <div>
                                            <h3 className="text-lg font-bold">{selectedTicket.subject}</h3>
                                            <p className="text-sm text-white/40">
                                                {selectedTicket.userName} ({selectedTicket.userEmail})
                                            </p>
                                        </div>
                                        <div className="flex gap-2">
                                            <Button size="sm" variant="outline" onClick={() => handleUpdateStatus('closed')}>
                                                Kapat
                                            </Button>
                                            <Button size="sm" variant="outline" onClick={() => handleUpdateStatus('resolved')}>
                                                Çözüldü
                                            </Button>
                                        </div>
                                    </div>

                                    <div className="flex-1 overflow-y-auto space-y-4 mb-4 pr-2 custom-scrollbar">
                                        {selectedTicket.messages?.map((msg, i) => (
                                            <div
                                                key={msg.id || i}
                                                className={cn(
                                                    'max-w-[80%] p-3 rounded-2xl text-sm',
                                                    msg.senderType === 'admin'
                                                        ? 'ml-auto bg-primary text-black rounded-tr-none'
                                                        : 'bg-white/5 border border-white/10 rounded-tl-none'
                                                )}
                                            >
                                                <p className="text-[10px] font-bold opacity-60 mb-1">{msg.senderName}</p>
                                                <p>{msg.content}</p>
                                                <p
                                                    className={cn(
                                                        'text-[10px] mt-1 text-right',
                                                        msg.senderType === 'admin' ? 'text-black/50' : 'text-white/30'
                                                    )}
                                                >
                                                    {msg.createdAt instanceof Timestamp
                                                        ? formatRelativeTime(msg.createdAt.toDate())
                                                        : 'Az önce'}
                                                </p>
                                            </div>
                                        ))}
                                    </div>

                                    <div className="flex gap-2 bg-white/5 p-2 rounded-xl">
                                        <input
                                            value={reply}
                                            onChange={(e: React.ChangeEvent<HTMLInputElement>) => setReply(e.target.value)}
                                            placeholder="Bir yanıt yazın..."
                                            className="flex-1 bg-transparent border-none outline-none px-2 text-sm text-white"
                                            onKeyDown={(e: React.KeyboardEvent<HTMLInputElement>) =>
                                                e.key === 'Enter' && handleSendReply()
                                            }
                                        />
                                        <Button size="icon" onClick={handleSendReply} loading={isSubmitting} disabled={!reply.trim()}>
                                            <span className="material-symbols-outlined">send</span>
                                        </Button>
                                    </div>
                                </Card>
                            ) : (
                                <div className="h-full flex flex-col items-center justify-center opacity-30 py-24 border border-dashed border-white/10 rounded-3xl">
                                    <span className="material-symbols-outlined text-6xl mb-4">forum</span>
                                    <p className="font-bold">Görüntülemek için bir talep seçin</p>
                                </div>
                            )}
                        </div>
                    </div>
                </main>
                <BottomNav />
            </div>
        </div>
    );
}
