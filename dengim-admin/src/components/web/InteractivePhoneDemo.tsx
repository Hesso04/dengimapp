'use client';

import { useState, useEffect, useRef, useMemo } from 'react';
import { cn } from '@/lib/utils';

type TabKey = 'discover' | 'likes' | 'chats' | 'profile';
type SwipeDir = 'left' | 'right' | 'up' | null;

interface DemoProfile {
    id: string;
    name: string;
    age: number;
    role: { tr: string; en: string };
    city: string;
    distance: string;
    goal: { tr: string; en: string };
    tier: 'platinum' | 'gold' | 'free';
    verified: boolean;
    online: boolean;
    voiceDuration: number;
    photos: string[];
    opener: { tr: string; en: string };
    reply: { tr: string; en: string };
    willMatch: boolean;
}

const DEMO_PROFILES: DemoProfile[] = [
    {
        id: 'ceren',
        name: 'Ceren',
        age: 24,
        role: { tr: 'Mimar', en: 'Architect' },
        city: 'İstanbul',
        distance: '4 km',
        goal: { tr: 'Ciddi İlişki', en: 'Serious' },
        tier: 'platinum',
        verified: true,
        online: true,
        voiceDuration: 12,
        photos: [
            'https://images.unsplash.com/photo-1494790108377-be9c29b29330?w=600&auto=format&fit=crop&q=80',
            'https://images.unsplash.com/photo-1517841905240-472988babdf9?w=600&auto=format&fit=crop&q=80',
        ],
        opener: {
            tr: 'Selam! Ses tanıtımın çok samimi gelmiş 😊',
            en: 'Hey! Your voice intro sounded really warm 😊',
        },
        reply: {
            tr: 'Harika! Kahve ve mimari konuşmayı çok severim. Uygulamada devam edelim mi?',
            en: 'Love that! Coffee and architecture are my favorites. Continue in the app?',
        },
        willMatch: true,
    },
    {
        id: 'kaan',
        name: 'Kaan',
        age: 27,
        role: { tr: 'Ürün Tasarımcısı', en: 'Product Designer' },
        city: 'İzmir',
        distance: '6 km',
        goal: { tr: 'Sohbet & Kahve', en: 'Coffee & Chat' },
        tier: 'gold',
        verified: true,
        online: true,
        voiceDuration: 9,
        photos: [
            'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=600&auto=format&fit=crop&q=80',
            'https://images.unsplash.com/photo-1500648767791-00dcc994a43e?w=600&auto=format&fit=crop&q=80',
        ],
        opener: {
            tr: 'Merhaba! Hafta sonu için güzel bir kahve rotası biliyorum.',
            en: 'Hi! I know a great weekend coffee spot.',
        },
        reply: {
            tr: 'Süper, ortak zevklerimiz benziyor! Uygulamada buluşalım.',
            en: 'Nice, we have a lot in common! Let’s catch up in the app.',
        },
        willMatch: true,
    },
    {
        id: 'defne',
        name: 'Defne',
        age: 25,
        role: { tr: 'Müzisyen', en: 'Musician' },
        city: 'Ankara',
        distance: '3 km',
        goal: { tr: 'Akışına Bıraktım', en: 'Go with the flow' },
        tier: 'free',
        verified: true,
        online: false,
        voiceDuration: 15,
        photos: [
            'https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=600&auto=format&fit=crop&q=80',
            'https://images.unsplash.com/photo-1524504388940-b1c1722653e1?w=600&auto=format&fit=crop&q=80',
        ],
        opener: {
            tr: 'Selam! Bu aralar hangi albümü dinliyorsun?',
            en: 'Hey! What album is on repeat for you lately?',
        },
        reply: {
            tr: 'Benim de listemde var! Tam sohbet için Dengim’de görüşelim.',
            en: 'It’s on my playlist too! Let’s keep chatting on Dengim.',
        },
        willMatch: false,
    },
];

interface ChatMsg {
    id: string;
    from: 'them' | 'me';
    text: string;
}

interface InteractivePhoneDemoProps {
    lang: 'tr' | 'en';
    onDownloadClick: () => void;
    isNewYear?: boolean;
}

export function InteractivePhoneDemo({ lang, onDownloadClick, isNewYear }: InteractivePhoneDemoProps) {
    const [tab, setTab] = useState<TabKey>('discover');
    const [isLight, setIsLight] = useState(false);

    // Discover state
    const [dismissedIds, setDismissedIds] = useState<string[]>([]);
    const [photoIndex, setPhotoIndex] = useState(0);
    const [swipeDir, setSwipeDir] = useState<SwipeDir>(null);
    const [searchOpen, setSearchOpen] = useState(false);
    const [searchQuery, setSearchQuery] = useState('');
    const [inlineToast, setInlineToast] = useState<string | null>(null);

    // Voice intro state
    const [isPlayingVoice, setIsPlayingVoice] = useState(false);
    const [voiceElapsed, setVoiceElapsed] = useState(0);

    // Match & chat state
    const [matchedIds, setMatchedIds] = useState<string[]>([]);
    const [matchOverlay, setMatchOverlay] = useState<DemoProfile | null>(null);
    const [activeChatId, setActiveChatId] = useState<string>('ceren');
    const [messagesByChat, setMessagesByChat] = useState<Record<string, ChatMsg[]>>({});
    const [typingChatId, setTypingChatId] = useState<string | null>(null);
    const [repliedChatIds, setRepliedChatIds] = useState<string[]>([]);
    const [unreadChatDot, setUnreadChatDot] = useState(false);
    const [likesPromptOpen, setLikesPromptOpen] = useState(false);

    const toastTimer = useRef<ReturnType<typeof setTimeout> | null>(null);
    const swipeTimer = useRef<ReturnType<typeof setTimeout> | null>(null);
    const replyTimer = useRef<ReturnType<typeof setTimeout> | null>(null);

    const copy = {
        tr: {
            hint: 'Etkileşimli önizleme · Dokun ve dene',
            dark: 'Koyu',
            light: 'Açık',
            searchPlaceholder: 'İsim, şehir veya meslek...',
            voiceLabel: 'Ses Profili',
            online: 'Aktif',
            offline: 'Az önce',
            tabDiscover: 'Keşfet',
            tabLikes: 'Beğeniler',
            tabChats: 'Mesajlar',
            tabProfile: 'Profil',
            matchTitle: 'Eşleştiniz!',
            matchSub: (name: string) => `Artık ${name} ile sohbet edebilirsin.`,
            sendMsg: 'Mesaj Gönder',
            keepExploring: 'Devam Et',
            emptyTitle: 'Demo turu tamamlandı',
            emptySub: 'Gerçek profiller, sesli tanıtımlar ve anlık eşleşmeler uygulamada seni bekliyor.',
            downloadCta: "Dengim'i İndir",
            resetDemo: 'Demoyu Sıfırla',
            noSearchResult: 'Eşleşen demo profil yok.',
            notifToast: 'Yeni bir Süper Beğeni bildirimin var',
            newMatches: 'Yeni Eşleşmeler',
            likesHeader: 'Seni Beğenenler',
            tapToUnlock: 'Görmek için indir',
            likesPromptTitle: 'Seni beğenenleri gör',
            likesPromptSub: 'Blurlu profilleri açmak ve anında eşleşmek için Dengim uygulamasını indir.',
            typing: 'yazıyor...',
            quickReplies: ['Selam, nasılsın? 👋', 'Kahve iyi fikir ☕'],
            chatCtaBanner: 'Gerçek sohbetlere başlamak için',
            chatInputPlaceholder: 'Mesajlaşmak için uygulamayı indir...',
            profileName: 'Sen, 26',
            profileSub: 'İstanbul · Profilin keşfedilmeye hazır',
            profileComplete: 'Profil tamamlanma',
            themeLabel: 'Görünüm Teması',
            themeDesc: 'Koyu & Açık monokrom geçişini dene',
            downloadFullTitle: 'Tam deneyime geç',
            downloadFullSub: 'Sınırsız keşif, sesli profil ve anlık bildirimler.',
        },
        en: {
            hint: 'Interactive preview · Tap to explore',
            dark: 'Dark',
            light: 'Light',
            searchPlaceholder: 'Name, city or job...',
            voiceLabel: 'Voice Intro',
            online: 'Active',
            offline: 'Recently',
            tabDiscover: 'Discover',
            tabLikes: 'Likes',
            tabChats: 'Chats',
            tabProfile: 'Profile',
            matchTitle: "It's a Match!",
            matchSub: (name: string) => `You can now message ${name}.`,
            sendMsg: 'Send Message',
            keepExploring: 'Keep Exploring',
            emptyTitle: 'Demo completed',
            emptySub: 'Real profiles, voice intros, and instant matches are waiting in the app.',
            downloadCta: 'Download Dengim',
            resetDemo: 'Reset Demo',
            noSearchResult: 'No matching demo profile.',
            notifToast: 'You have a new Super Like alert',
            newMatches: 'New Matches',
            likesHeader: 'Liked You',
            tapToUnlock: 'Download to view',
            likesPromptTitle: 'See who liked you',
            likesPromptSub: 'Download Dengim to unlock blurred likes and match instantly.',
            typing: 'typing...',
            quickReplies: ['Hey, how are you? 👋', 'Coffee sounds great ☕'],
            chatCtaBanner: 'For real conversations,',
            chatInputPlaceholder: 'Download the app to chat...',
            profileName: 'You, 26',
            profileSub: 'Istanbul · Ready to be discovered',
            profileComplete: 'Profile completion',
            themeLabel: 'App Theme',
            themeDesc: 'Preview calm Dark & Light modes',
            downloadFullTitle: 'Unlock the full app',
            downloadFullSub: 'Unlimited discovery, voice profiles, and instant alerts.',
        },
    }[lang];

    const showToast = (msg: string) => {
        setInlineToast(msg);
        if (toastTimer.current) clearTimeout(toastTimer.current);
        toastTimer.current = setTimeout(() => setInlineToast(null), 2000);
    };

    const availableProfiles = useMemo(() => {
        const q = searchQuery.trim().toLowerCase();
        return DEMO_PROFILES.filter((p) => {
            if (dismissedIds.includes(p.id) && !q) return false;
            if (!q) return true;
            return (
                p.name.toLowerCase().includes(q) ||
                p.city.toLowerCase().includes(q) ||
                p.role[lang].toLowerCase().includes(q)
            );
        });
    }, [dismissedIds, searchQuery, lang]);

    const currentProfile = availableProfiles[0] || null;
    const activeChatProfile =
        DEMO_PROFILES.find((p) => p.id === activeChatId) || DEMO_PROFILES[0];

    const currentChatMessages: ChatMsg[] = useMemo(() => {
        const existing = messagesByChat[activeChatProfile.id];
        if (existing) return existing;
        return [{ id: 'opener', from: 'them', text: activeChatProfile.opener[lang] }];
    }, [messagesByChat, activeChatProfile, lang]);

    // Voice intro timer
    useEffect(() => {
        if (!isPlayingVoice || !currentProfile) return;
        const interval = setInterval(() => {
            setVoiceElapsed((prev) => {
                if (prev + 1 >= currentProfile.voiceDuration) {
                    setIsPlayingVoice(false);
                    return 0;
                }
                return prev + 1;
            });
        }, 1000);
        return () => clearInterval(interval);
    }, [isPlayingVoice, currentProfile]);

    // Reset voice state when active card changes
    useEffect(() => {
        setIsPlayingVoice(false);
        setVoiceElapsed(0);
        setPhotoIndex(0);
    }, [currentProfile?.id]);

    useEffect(() => {
        return () => {
            if (toastTimer.current) clearTimeout(toastTimer.current);
            if (swipeTimer.current) clearTimeout(swipeTimer.current);
            if (replyTimer.current) clearTimeout(replyTimer.current);
        };
    }, []);

    const formatSec = (s: number) => `0:${s.toString().padStart(2, '0')}`;

    const handleSwipe = (action: 'dislike' | 'like' | 'super_like') => {
        if (!currentProfile || swipeDir) return;
        const target = currentProfile;
        setIsPlayingVoice(false);
        setSwipeDir(action === 'dislike' ? 'left' : action === 'super_like' ? 'up' : 'right');

        swipeTimer.current = setTimeout(() => {
            setDismissedIds((prev) => (prev.includes(target.id) ? prev : [...prev, target.id]));
            setSearchQuery('');
            setSearchOpen(false);
            setSwipeDir(null);

            if (action === 'super_like' || (action === 'like' && target.willMatch)) {
                setMatchedIds((prev) => (prev.includes(target.id) ? prev : [target.id, ...prev]));
                setMatchOverlay(target);
                setUnreadChatDot(true);
            }
        }, 240);
    };

    const handleOpenChat = (profile: DemoProfile) => {
        setMatchOverlay(null);
        setActiveChatId(profile.id);
        setUnreadChatDot(false);
        setTab('chats');
    };

    const handleQuickReply = (text: string) => {
        const chatId = activeChatProfile.id;
        if (typingChatId === chatId) return;

        const base = messagesByChat[chatId] || [
            { id: 'opener', from: 'them', text: activeChatProfile.opener[lang] },
        ];
        const nextWithMe: ChatMsg[] = [
            ...base,
            { id: `me-${Date.now()}`, from: 'me', text },
        ];
        setMessagesByChat((prev) => ({ ...prev, [chatId]: nextWithMe }));
        setTypingChatId(chatId);

        replyTimer.current = setTimeout(() => {
            setMessagesByChat((prev) => ({
                ...prev,
                [chatId]: [
                    ...(prev[chatId] || nextWithMe),
                    { id: `them-${Date.now()}`, from: 'them', text: activeChatProfile.reply[lang] },
                ],
            }));
            setTypingChatId(null);
            setRepliedChatIds((prev) => (prev.includes(chatId) ? prev : [...prev, chatId]));
        }, 850);
    };

    const handleResetDemo = () => {
        setDismissedIds([]);
        setSearchQuery('');
        setSearchOpen(false);
        setPhotoIndex(0);
        setIsPlayingVoice(false);
        setVoiceElapsed(0);
        setSwipeDir(null);
        setMatchOverlay(null);
    };

    // Theme tokens inside the phone simulator
    const sBg = isLight ? 'bg-[#FAFAFA]' : 'bg-[#0B0B0D]';
    const sCard = isLight ? 'bg-white' : 'bg-[#141417]';
    const sSurface = isLight ? 'bg-[#F4F4F5]' : 'bg-[#1B1B20]';
    const sBorder = isLight ? 'border-[#E4E4E7]' : 'border-white/[0.08]';
    const sText = isLight ? 'text-[#111113]' : 'text-white';
    const sMuted = isLight ? 'text-[#71717A]' : 'text-zinc-400';
    const sPrimaryBtn = isLight ? 'bg-[#111113] text-white' : 'bg-white text-zinc-950';
    const sHeaderBtn = isLight
        ? 'bg-[#F4F4F5] border-[#E4E4E7] text-[#111113]'
        : 'bg-zinc-900 border-white/10 text-zinc-200';

    const matchedProfiles = DEMO_PROFILES.filter((p) => matchedIds.includes(p.id));
    const displayMatches = matchedProfiles.length > 0 ? matchedProfiles : [DEMO_PROFILES[0]];

    return (
        <div className="flex flex-col items-center">
            {/* Hardware Frame */}
            <div className="relative w-[300px] sm:w-[320px]">
                <div
                    className={cn(
                        'absolute -inset-6 rounded-[3.5rem] blur-2xl pointer-events-none transition-opacity',
                        isNewYear ? 'bg-white/[0.045]' : 'bg-white/[0.025]'
                    )}
                />
                <div
                    className={cn(
                        'relative rounded-[2.85rem] bg-[#141417] border p-2 shadow-[0_32px_90px_rgba(0,0,0,0.75)] transition-colors',
                        isNewYear ? 'border-white/25' : 'border-white/15'
                    )}
                >
                    <div
                        className={cn(
                            'rounded-[2.35rem] overflow-hidden border h-[576px] flex flex-col relative transition-colors duration-300',
                            sBg,
                            isLight ? 'border-black/10' : 'border-white/[0.06]'
                        )}
                    >
                        {/* Status bar & notch */}
                        <div className={cn('px-5 pt-2.5 pb-1.5 flex items-center justify-between text-[10px] font-semibold shrink-0', sText)}>
                            <span className="tabular-nums">09:41</span>
                            <div className="w-16 h-4 rounded-full bg-black border border-white/10" />
                            <div className="flex items-center gap-1">
                                <span className="material-symbols-outlined" style={{ fontSize: 13 }}>signal_cellular_alt</span>
                                <span className="material-symbols-outlined" style={{ fontSize: 13 }}>wifi</span>
                                <span className="material-symbols-outlined" style={{ fontSize: 13 }}>battery_full</span>
                            </div>
                        </div>

                        {/* Inline App Header */}
                        <div className={cn('px-3.5 py-2 flex items-center justify-between border-b shrink-0 relative', sBorder)}>
                            <div className="flex items-center gap-1.5">
                                <button
                                    type="button"
                                    onClick={() => setTab('profile')}
                                    aria-label="Profil"
                                    className={cn(
                                        'w-7 h-7 rounded-full border flex items-center justify-center text-[10px] font-bold transition-transform active:scale-90 cursor-pointer',
                                        sHeaderBtn
                                    )}
                                >
                                    S
                                </button>
                                <button
                                    type="button"
                                    onClick={() => {
                                        if (tab !== 'discover') setTab('discover');
                                        setSearchOpen((v) => !v);
                                        if (searchOpen) setSearchQuery('');
                                    }}
                                    aria-label="Ara"
                                    className={cn(
                                        'w-7 h-7 rounded-lg border flex items-center justify-center transition-all active:scale-90 cursor-pointer',
                                        searchOpen ? sPrimaryBtn : sHeaderBtn
                                    )}
                                >
                                    <span className="material-symbols-outlined" style={{ fontSize: 15 }}>search</span>
                                </button>
                            </div>

                            <span className={cn('text-[11px] font-extrabold tracking-[0.16em] select-none', sText)}>
                                DENGİM
                            </span>

                            <div className="flex items-center gap-1.5">
                                <button
                                    type="button"
                                    onClick={() => showToast(copy.notifToast)}
                                    aria-label="Bildirimler"
                                    className={cn(
                                        'relative w-7 h-7 rounded-lg border flex items-center justify-center transition-transform active:scale-90 cursor-pointer',
                                        sHeaderBtn
                                    )}
                                >
                                    <span className="material-symbols-outlined" style={{ fontSize: 15 }}>notifications</span>
                                    <span className={cn('absolute top-1 right-1 w-1.5 h-1.5 rounded-full', isLight ? 'bg-black' : 'bg-white')} />
                                </button>
                                <button
                                    type="button"
                                    onClick={() => setIsLight((v) => !v)}
                                    aria-label="Tema Değiştir"
                                    title={isLight ? copy.dark : copy.light}
                                    className={cn(
                                        'w-7 h-7 rounded-lg flex items-center justify-center transition-transform active:scale-90 cursor-pointer',
                                        sPrimaryBtn
                                    )}
                                >
                                    <span className="material-symbols-outlined" style={{ fontSize: 15 }}>
                                        {isLight ? 'dark_mode' : 'light_mode'}
                                    </span>
                                </button>
                            </div>
                        </div>

                        {/* Inline Toast */}
                        {inlineToast && (
                            <div className="absolute top-[86px] inset-x-4 z-40 animate-slide-up pointer-events-none">
                                <div className={cn(
                                    'px-3 py-2 rounded-xl text-[11px] font-semibold text-center shadow-lg border',
                                    isLight
                                        ? 'bg-[#111113] text-white border-black/10'
                                        : 'bg-zinc-900 text-white border-white/15'
                                )}>
                                    {inlineToast}
                                </div>
                            </div>
                        )}

                        {/* Main Screen Body */}
                        <div className="flex-1 overflow-hidden relative flex flex-col">
                            {/* ── TAB 1: DISCOVER ── */}
                            {tab === 'discover' && (
                                <div className="flex-1 flex flex-col p-3 gap-2.5 overflow-hidden">
                                    {searchOpen && (
                                        <div className={cn('flex items-center gap-2 px-2.5 h-8 rounded-xl border shrink-0 animate-fade-in', sSurface, sBorder)}>
                                            <span className={cn('material-symbols-outlined', sMuted)} style={{ fontSize: 15 }}>search</span>
                                            <input
                                                type="text"
                                                value={searchQuery}
                                                onChange={(e) => setSearchQuery(e.target.value)}
                                                placeholder={copy.searchPlaceholder}
                                                className={cn(
                                                    'flex-1 bg-transparent border-none text-[11px] focus:outline-none focus:ring-0 focus:shadow-none min-w-0',
                                                    sText,
                                                    isLight ? 'placeholder:text-zinc-500' : 'placeholder:text-zinc-500'
                                                )}
                                            />
                                            {searchQuery && (
                                                <button
                                                    type="button"
                                                    onClick={() => setSearchQuery('')}
                                                    className={cn('text-xs cursor-pointer', sMuted)}
                                                >
                                                    <span className="material-symbols-outlined block" style={{ fontSize: 14 }}>close</span>
                                                </button>
                                            )}
                                        </div>
                                    )}

                                    {currentProfile ? (
                                        <div
                                            key={currentProfile.id}
                                            className={cn(
                                                'flex-1 relative rounded-2xl overflow-hidden border bg-zinc-900 flex flex-col justify-end transition-all duration-200 ease-out',
                                                isLight ? 'border-black/10' : 'border-white/15',
                                                swipeDir === 'left' && '-translate-x-10 -rotate-3 opacity-0',
                                                swipeDir === 'right' && 'translate-x-10 rotate-3 opacity-0',
                                                swipeDir === 'up' && '-translate-y-8 scale-95 opacity-0'
                                            )}
                                        >
                                            {/* Photo */}
                                            <img
                                                src={currentProfile.photos[photoIndex] || currentProfile.photos[0]}
                                                alt={currentProfile.name}
                                                className="absolute inset-0 w-full h-full object-cover select-none"
                                            />

                                            {/* Tap zones to flip photos */}
                                            <button
                                                type="button"
                                                aria-label="Önceki fotoğraf"
                                                onClick={() => setPhotoIndex((i) => Math.max(0, i - 1))}
                                                className="absolute left-0 top-0 bottom-36 w-1/2 z-10 cursor-pointer"
                                            />
                                            <button
                                                type="button"
                                                aria-label="Sonraki fotoğraf"
                                                onClick={() =>
                                                    setPhotoIndex((i) =>
                                                        Math.min(currentProfile.photos.length - 1, i + 1)
                                                    )
                                                }
                                                className="absolute right-0 top-0 bottom-36 w-1/2 z-10 cursor-pointer"
                                            />

                                            {/* Top photo indicators */}
                                            <div className="absolute top-2.5 inset-x-3 flex gap-1 z-20 pointer-events-none">
                                                {currentProfile.photos.map((_, idx) => (
                                                    <span
                                                        key={idx}
                                                        className={cn(
                                                            'h-0.5 flex-1 rounded-full transition-all duration-200',
                                                            idx === photoIndex ? 'bg-white' : 'bg-white/35'
                                                        )}
                                                    />
                                                ))}
                                            </div>

                                            {/* Swipe stamp feedback */}
                                            {swipeDir === 'right' && (
                                                <div className="absolute top-12 left-4 z-30 px-3 py-1 rounded-lg bg-white text-zinc-950 text-xs font-extrabold tracking-widest border border-black/10">
                                                    BEĞEN
                                                </div>
                                            )}
                                            {swipeDir === 'left' && (
                                                <div className="absolute top-12 right-4 z-30 px-3 py-1 rounded-lg bg-black/85 text-white text-xs font-extrabold tracking-widest border border-white/30">
                                                    GEÇ
                                                </div>
                                            )}
                                            {swipeDir === 'up' && (
                                                <div className="absolute top-12 left-1/2 -translate-x-1/2 z-30 px-3 py-1 rounded-lg bg-white text-zinc-950 text-xs font-extrabold tracking-widest">
                                                    SÜPER
                                                </div>
                                            )}

                                            {/* Online badge */}
                                            <div className="absolute top-5 right-3 z-20 px-2.5 py-0.5 rounded-full bg-black/60 backdrop-blur-md border border-white/15 flex items-center gap-1.5 pointer-events-none">
                                                <span
                                                    className={cn(
                                                        'w-1.5 h-1.5 rounded-full',
                                                        currentProfile.online ? 'bg-emerald-400' : 'bg-zinc-400'
                                                    )}
                                                />
                                                <span className="text-[9.5px] font-semibold text-white">
                                                    {currentProfile.online ? copy.online : copy.offline}
                                                </span>
                                            </div>

                                            {/* Scrim */}
                                            <div className="absolute inset-x-0 bottom-0 h-64 bg-gradient-to-t from-black/92 via-black/60 to-transparent z-10 pointer-events-none" />

                                            {/* Card overlay content */}
                                            <div className="relative z-20 p-3.5 space-y-2.5">
                                                {/* Interactive Voice Player */}
                                                <button
                                                    type="button"
                                                    onClick={() => setIsPlayingVoice((p) => !p)}
                                                    className="w-full flex items-center gap-2.5 px-2.5 py-2 rounded-xl bg-black/60 hover:bg-black/75 backdrop-blur-md border border-white/15 transition-colors cursor-pointer text-left"
                                                >
                                                    <div className="w-7 h-7 rounded-full bg-white text-zinc-950 flex items-center justify-center shrink-0">
                                                        <span className="material-symbols-outlined" style={{ fontSize: 16, fontVariationSettings: "'FILL' 1" }}>
                                                            {isPlayingVoice ? 'pause' : 'play_arrow'}
                                                        </span>
                                                    </div>
                                                    <div className="flex-1 min-w-0">
                                                        <div className="text-[9px] uppercase tracking-wider text-zinc-300 font-semibold">
                                                            {copy.voiceLabel}
                                                        </div>
                                                        <div className="flex items-center gap-0.5 h-3 mt-0.5">
                                                            {[35, 65, 92, 48, 82, 56, 78, 42, 88, 60, 50, 74].map((h, i) => (
                                                                <span
                                                                    key={i}
                                                                    className={cn(
                                                                        'w-0.5 rounded-full transition-all duration-300',
                                                                        isPlayingVoice
                                                                            ? 'bg-white animate-pulse'
                                                                            : 'bg-white/75'
                                                                    )}
                                                                    style={{
                                                                        height: `${h}%`,
                                                                        animationDelay: isPlayingVoice ? `${i * 0.08}s` : undefined,
                                                                    }}
                                                                />
                                                            ))}
                                                        </div>
                                                    </div>
                                                    <span className="text-[9.5px] font-semibold text-zinc-200 tabular-nums shrink-0">
                                                        {isPlayingVoice
                                                            ? formatSec(voiceElapsed)
                                                            : formatSec(currentProfile.voiceDuration)}
                                                    </span>
                                                </button>

                                                {/* Name & Badges */}
                                                <div>
                                                    <div className="flex items-center gap-1.5 flex-wrap">
                                                        <span className="text-[19px] font-bold text-white tracking-tight leading-none">
                                                            {currentProfile.name}, {currentProfile.age}
                                                        </span>
                                                        {currentProfile.verified && (
                                                            <span className="material-symbols-outlined text-white" style={{ fontSize: 16, fontVariationSettings: "'FILL' 1" }}>
                                                                verified
                                                            </span>
                                                        )}
                                                        {currentProfile.tier === 'platinum' && (
                                                            <span className="px-1.5 py-0.5 rounded-full bg-white text-zinc-950 text-[8px] font-extrabold tracking-wider uppercase">
                                                                PLATINUM
                                                            </span>
                                                        )}
                                                        {currentProfile.tier === 'gold' && (
                                                            <span className="px-1.5 py-0.5 rounded-full bg-black/70 border border-white/50 text-white text-[8px] font-extrabold tracking-wider uppercase">
                                                                GOLD
                                                            </span>
                                                        )}
                                                    </div>
                                                    <div className="flex items-center gap-1.5 mt-1.5">
                                                        <span className="px-2 py-0.5 rounded-full bg-white/15 border border-white/15 text-[9.5px] font-semibold text-white">
                                                            {currentProfile.goal[lang]}
                                                        </span>
                                                        <span className="text-[11px] text-zinc-200 font-medium truncate">
                                                            {currentProfile.role[lang]}
                                                        </span>
                                                    </div>
                                                    <div className="flex items-center gap-1 mt-1 text-[10.5px] text-zinc-300">
                                                        <span className="material-symbols-outlined" style={{ fontSize: 13 }}>location_on</span>
                                                        <span>
                                                            {currentProfile.city} · {currentProfile.distance}
                                                        </span>
                                                    </div>
                                                </div>

                                                {/* Action Circles */}
                                                <div className="pt-1 flex items-center justify-center gap-3.5">
                                                    <button
                                                        type="button"
                                                        onClick={() => handleSwipe('dislike')}
                                                        aria-label="Geç"
                                                        className="w-10 h-10 rounded-full bg-black/60 border border-white/25 text-white flex items-center justify-center hover:bg-black/85 active:scale-90 transition-all cursor-pointer"
                                                    >
                                                        <span className="material-symbols-outlined" style={{ fontSize: 19 }}>close</span>
                                                    </button>
                                                    <button
                                                        type="button"
                                                        onClick={() => handleSwipe('super_like')}
                                                        aria-label="Süper Beğeni"
                                                        className="w-9 h-9 rounded-full bg-black/60 border border-white/35 text-white flex items-center justify-center hover:bg-black/85 active:scale-90 transition-all cursor-pointer"
                                                    >
                                                        <span className="material-symbols-outlined" style={{ fontSize: 17, fontVariationSettings: "'FILL' 1" }}>
                                                            star
                                                        </span>
                                                    </button>
                                                    <button
                                                        type="button"
                                                        onClick={() => handleSwipe('like')}
                                                        aria-label="Beğen"
                                                        className="w-11 h-11 rounded-full bg-white text-zinc-950 flex items-center justify-center hover:bg-zinc-200 active:scale-90 transition-all cursor-pointer"
                                                    >
                                                        <span className="material-symbols-outlined" style={{ fontSize: 21, fontVariationSettings: "'FILL' 1" }}>
                                                            favorite
                                                        </span>
                                                    </button>
                                                </div>
                                            </div>
                                        </div>
                                    ) : searchQuery.trim() ? (
                                        <div className={cn('flex-1 rounded-2xl border flex flex-col items-center justify-center p-6 text-center gap-3', sCard, sBorder)}>
                                            <span className={cn('material-symbols-outlined text-3xl', sMuted)}>person_search</span>
                                            <p className={cn('text-xs font-medium', sMuted)}>{copy.noSearchResult}</p>
                                            <button
                                                type="button"
                                                onClick={() => setSearchQuery('')}
                                                className={cn('px-3 py-1.5 rounded-lg text-[11px] font-semibold cursor-pointer', sPrimaryBtn)}
                                            >
                                                {copy.resetDemo}
                                            </button>
                                        </div>
                                    ) : (
                                        <div className={cn('flex-1 rounded-2xl border flex flex-col items-center justify-center p-6 text-center gap-3', sCard, sBorder)}>
                                            <div className={cn('w-12 h-12 rounded-2xl flex items-center justify-center border', sSurface, sBorder, sText)}>
                                                <span className="material-symbols-outlined text-2xl">favorite</span>
                                            </div>
                                            <h4 className={cn('text-sm font-bold', sText)}>{copy.emptyTitle}</h4>
                                            <p className={cn('text-[11px] leading-relaxed', sMuted)}>{copy.emptySub}</p>
                                            <button
                                                type="button"
                                                onClick={onDownloadClick}
                                                className={cn('w-full mt-2 py-2.5 rounded-xl text-xs font-bold transition-transform active:scale-95 cursor-pointer', sPrimaryBtn)}
                                            >
                                                {copy.downloadCta}
                                            </button>
                                            <button
                                                type="button"
                                                onClick={handleResetDemo}
                                                className={cn('text-[11px] font-medium hover:underline cursor-pointer', sMuted)}
                                            >
                                                {copy.resetDemo}
                                            </button>
                                        </div>
                                    )}
                                </div>
                            )}

                            {/* ── TAB 2: LIKES ── */}
                            {tab === 'likes' && (
                                <div className="flex-1 overflow-y-auto scrollbar-hide p-3.5 space-y-4">
                                    <div>
                                        <p className={cn('text-[10px] font-bold uppercase tracking-wider mb-2', sMuted)}>
                                            {copy.newMatches}
                                        </p>
                                        <div className="flex gap-2.5 overflow-x-auto scrollbar-hide pb-1">
                                            {displayMatches.map((p) => (
                                                <button
                                                    key={p.id}
                                                    type="button"
                                                    onClick={() => handleOpenChat(p)}
                                                    className="flex flex-col items-center gap-1 shrink-0 cursor-pointer group"
                                                >
                                                    <div className={cn('w-14 h-14 rounded-2xl overflow-hidden border relative', sBorder)}>
                                                        <img src={p.photos[0]} alt={p.name} className="w-full h-full object-cover group-hover:scale-105 transition-transform" />
                                                        {p.tier !== 'free' && (
                                                            <span className="absolute top-1 right-1 w-3.5 h-3.5 rounded-full bg-white text-zinc-950 flex items-center justify-center">
                                                                <span className="material-symbols-outlined" style={{ fontSize: 10 }}>
                                                                    {p.tier === 'platinum' ? 'workspace_premium' : 'star'}
                                                                </span>
                                                            </span>
                                                        )}
                                                    </div>
                                                    <span className={cn('text-[10px] font-semibold', sText)}>{p.name}</span>
                                                </button>
                                            ))}
                                        </div>
                                    </div>

                                    <div>
                                        <div className="flex items-center justify-between mb-2">
                                            <p className={cn('text-[10px] font-bold uppercase tracking-wider', sMuted)}>
                                                {copy.likesHeader}
                                            </p>
                                            <span className={cn('material-symbols-outlined', sMuted)} style={{ fontSize: 14 }}>lock</span>
                                        </div>

                                        <div className="grid grid-cols-2 gap-2.5">
                                            {DEMO_PROFILES.concat([DEMO_PROFILES[0]]).map((p, idx) => (
                                                <button
                                                    key={`${p.id}-${idx}`}
                                                    type="button"
                                                    onClick={() => setLikesPromptOpen(true)}
                                                    className={cn(
                                                        'relative h-36 rounded-2xl overflow-hidden border cursor-pointer group',
                                                        sBorder
                                                    )}
                                                >
                                                    <img
                                                        src={p.photos[idx % p.photos.length]}
                                                        alt=""
                                                        className="w-full h-full object-cover blur-md scale-110 opacity-75 group-hover:opacity-90 transition-opacity"
                                                    />
                                                    <div className="absolute inset-0 bg-black/35 flex flex-col items-center justify-center p-2 text-center gap-1.5">
                                                        <div className="w-8 h-8 rounded-full bg-black/65 border border-white/25 flex items-center justify-center text-white">
                                                            <span className="material-symbols-outlined" style={{ fontSize: 16 }}>lock</span>
                                                        </div>
                                                        <span className="text-[9.5px] font-semibold text-white">
                                                            {copy.tapToUnlock}
                                                        </span>
                                                    </div>
                                                </button>
                                            ))}
                                        </div>
                                    </div>

                                    {likesPromptOpen && (
                                        <div className={cn('p-3.5 rounded-2xl border space-y-2 animate-slide-up', sCard, sBorder)}>
                                            <p className={cn('text-xs font-bold', sText)}>{copy.likesPromptTitle}</p>
                                            <p className={cn('text-[10.5px] leading-relaxed', sMuted)}>{copy.likesPromptSub}</p>
                                            <button
                                                type="button"
                                                onClick={onDownloadClick}
                                                className={cn('w-full py-2 rounded-xl text-[11px] font-bold cursor-pointer', sPrimaryBtn)}
                                            >
                                                {copy.downloadCta}
                                            </button>
                                        </div>
                                    )}
                                </div>
                            )}

                            {/* ── TAB 3: CHATS ── */}
                            {tab === 'chats' && (
                                <div className="flex-1 flex flex-col overflow-hidden">
                                    {/* Chat Top Strip */}
                                    <div className={cn('px-3.5 py-2.5 border-b flex items-center gap-2.5 shrink-0', sBorder)}>
                                        <div className="relative">
                                            <img
                                                src={activeChatProfile.photos[0]}
                                                alt={activeChatProfile.name}
                                                className="w-8 h-8 rounded-full object-cover"
                                            />
                                            <span className={cn('absolute bottom-0 right-0 w-2.5 h-2.5 rounded-full bg-emerald-400 border-2', isLight ? 'border-white' : 'border-[#0B0B0D]')} />
                                        </div>
                                        <div className="min-w-0 flex-1">
                                            <div className="flex items-center gap-1">
                                                <span className={cn('text-xs font-bold truncate', sText)}>
                                                    {activeChatProfile.name}
                                                </span>
                                                {activeChatProfile.tier !== 'free' && (
                                                    <span className={cn(
                                                        'text-[8px] font-extrabold px-1 py-0.5 rounded uppercase',
                                                        activeChatProfile.tier === 'platinum'
                                                            ? sPrimaryBtn
                                                            : cn('border', sBorder, sMuted)
                                                    )}>
                                                        {activeChatProfile.tier}
                                                    </span>
                                                )}
                                            </div>
                                            <p className="text-[9.5px] text-emerald-400 font-medium">
                                                {typingChatId === activeChatProfile.id ? copy.typing : copy.online}
                                            </p>
                                        </div>
                                    </div>

                                    {/* Message Feed */}
                                    <div className="flex-1 overflow-y-auto scrollbar-hide p-3 space-y-2.5">
                                        {currentChatMessages.map((msg) => (
                                            <div
                                                key={msg.id}
                                                className={cn(
                                                    'flex animate-slide-up',
                                                    msg.from === 'me' ? 'justify-end' : 'justify-start'
                                                )}
                                            >
                                                <div
                                                    className={cn(
                                                        'max-w-[82%] px-3 py-2 rounded-2xl text-[11px] leading-relaxed',
                                                        msg.from === 'me'
                                                            ? cn(sPrimaryBtn, 'rounded-br-sm font-medium')
                                                            : cn(sSurface, sText, 'border', sBorder, 'rounded-bl-sm')
                                                    )}
                                                >
                                                    {msg.text}
                                                </div>
                                            </div>
                                        ))}

                                        {typingChatId === activeChatProfile.id && (
                                            <div className="flex justify-start animate-fade-in">
                                                <div className={cn('px-3 py-2.5 rounded-2xl rounded-bl-sm border flex gap-1', sSurface, sBorder)}>
                                                    <span className={cn('w-1.5 h-1.5 rounded-full animate-bounce', isLight ? 'bg-zinc-500' : 'bg-zinc-400')} />
                                                    <span className={cn('w-1.5 h-1.5 rounded-full animate-bounce', isLight ? 'bg-zinc-500' : 'bg-zinc-400')} style={{ animationDelay: '0.12s' }} />
                                                    <span className={cn('w-1.5 h-1.5 rounded-full animate-bounce', isLight ? 'bg-zinc-500' : 'bg-zinc-400')} style={{ animationDelay: '0.24s' }} />
                                                </div>
                                            </div>
                                        )}

                                        {repliedChatIds.includes(activeChatProfile.id) && (
                                            <div className={cn('p-3 rounded-2xl border text-center space-y-2 mt-2 animate-slide-up', sCard, sBorder)}>
                                                <p className={cn('text-[10.5px] font-medium', sMuted)}>
                                                    {copy.chatCtaBanner}
                                                </p>
                                                <button
                                                    type="button"
                                                    onClick={onDownloadClick}
                                                    className={cn('w-full py-2 rounded-xl text-[11px] font-bold cursor-pointer', sPrimaryBtn)}
                                                >
                                                    {copy.downloadCta}
                                                </button>
                                            </div>
                                        )}
                                    </div>

                                    {/* Quick Reply Chips */}
                                    <div className="px-3 pb-2 flex gap-1.5 overflow-x-auto scrollbar-hide shrink-0">
                                        {copy.quickReplies.map((reply) => (
                                            <button
                                                key={reply}
                                                type="button"
                                                onClick={() => handleQuickReply(reply)}
                                                className={cn(
                                                    'px-2.5 py-1.5 rounded-full text-[10.5px] font-semibold border whitespace-nowrap transition-transform active:scale-95 cursor-pointer',
                                                    sCard,
                                                    sBorder,
                                                    sText
                                                )}
                                            >
                                                {reply}
                                            </button>
                                        ))}
                                    </div>

                                    {/* Locked Input */}
                                    <button
                                        type="button"
                                        onClick={onDownloadClick}
                                        className={cn('mx-3 mb-2.5 px-3 py-2 rounded-xl border flex items-center justify-between text-[10.5px] shrink-0 cursor-pointer', sSurface, sBorder, sMuted)}
                                    >
                                        <span className="truncate">{copy.chatInputPlaceholder}</span>
                                        <span className="material-symbols-outlined shrink-0" style={{ fontSize: 16 }}>arrow_upward</span>
                                    </button>
                                </div>
                            )}

                            {/* ── TAB 4: PROFILE ── */}
                            {tab === 'profile' && (
                                <div className="flex-1 overflow-y-auto scrollbar-hide p-3.5 space-y-3">
                                    <div className={cn('p-4 rounded-2xl border flex items-center gap-3', sCard, sBorder)}>
                                        <div className={cn('w-12 h-12 rounded-full flex items-center justify-center text-base font-extrabold shrink-0', sPrimaryBtn)}>
                                            S
                                        </div>
                                        <div className="min-w-0 flex-1">
                                            <div className="flex items-center gap-1.5 flex-wrap">
                                                <span className={cn('text-sm font-bold', sText)}>{copy.profileName}</span>
                                                <span className={cn('px-1.5 py-0.5 rounded-full text-[8px] font-extrabold tracking-wider uppercase', sPrimaryBtn)}>
                                                    PLATINUM
                                                </span>
                                            </div>
                                            <p className={cn('text-[10.5px] mt-0.5 truncate', sMuted)}>{copy.profileSub}</p>
                                        </div>
                                    </div>

                                    <div className={cn('p-3.5 rounded-2xl border space-y-2', sCard, sBorder)}>
                                        <div className="flex items-center justify-between text-[11px]">
                                            <span className={cn('font-semibold', sText)}>{copy.profileComplete}</span>
                                            <span className={cn('font-bold tabular-nums', sText)}>%100</span>
                                        </div>
                                        <div className={cn('h-1.5 rounded-full overflow-hidden', sSurface)}>
                                            <div className={cn('h-full w-full rounded-full', isLight ? 'bg-[#111113]' : 'bg-white')} />
                                        </div>
                                    </div>

                                    {/* Interactive Theme Toggle */}
                                    <div className={cn('p-3.5 rounded-2xl border flex items-center justify-between gap-2', sCard, sBorder)}>
                                        <div className="min-w-0">
                                            <p className={cn('text-xs font-bold', sText)}>{copy.themeLabel}</p>
                                            <p className={cn('text-[10px] mt-0.5', sMuted)}>{copy.themeDesc}</p>
                                        </div>
                                        <button
                                            type="button"
                                            onClick={() => setIsLight((v) => !v)}
                                            className={cn(
                                                'relative w-11 h-6 rounded-full transition-colors shrink-0 cursor-pointer',
                                                isLight ? 'bg-[#111113]' : 'bg-white'
                                            )}
                                        >
                                            <span
                                                className={cn(
                                                    'absolute top-1 w-4 h-4 rounded-full transition-all',
                                                    isLight ? 'left-6 bg-white' : 'left-1 bg-zinc-950'
                                                )}
                                            />
                                        </button>
                                    </div>

                                    <div className={cn('p-4 rounded-2xl border text-center space-y-2.5', sCard, sBorder)}>
                                        <p className={cn('text-xs font-bold', sText)}>{copy.downloadFullTitle}</p>
                                        <p className={cn('text-[10.5px] leading-relaxed', sMuted)}>{copy.downloadFullSub}</p>
                                        <button
                                            type="button"
                                            onClick={onDownloadClick}
                                            className={cn('w-full py-2.5 rounded-xl text-xs font-bold transition-transform active:scale-95 cursor-pointer', sPrimaryBtn)}
                                        >
                                            {copy.downloadCta}
                                        </button>
                                    </div>
                                </div>
                            )}

                            {/* ── MATCH OVERLAY INSIDE PHONE ── */}
                            {matchOverlay && (
                                <div className="absolute inset-0 z-50 bg-black/92 backdrop-blur-sm p-5 flex flex-col items-center justify-center text-center animate-fade-in">
                                    <h4 className="text-2xl font-extrabold text-white tracking-tight">
                                        {copy.matchTitle}
                                    </h4>
                                    <p className="text-xs text-zinc-400 mt-1.5 mb-7">
                                        {copy.matchSub(matchOverlay.name)}
                                    </p>

                                    <div className="relative flex items-center justify-center gap-3 mb-8">
                                        <div className="w-16 h-16 rounded-full bg-zinc-800 border-2 border-white flex items-center justify-center text-lg font-extrabold text-white">
                                            S
                                        </div>
                                        <div className="w-16 h-16 rounded-full overflow-hidden border-2 border-white">
                                            <img
                                                src={matchOverlay.photos[0]}
                                                alt={matchOverlay.name}
                                                className="w-full h-full object-cover"
                                            />
                                        </div>
                                        <div className="absolute w-7 h-7 rounded-full bg-[#111113] border-2 border-white flex items-center justify-center text-white">
                                            <span className="material-symbols-outlined" style={{ fontSize: 13, fontVariationSettings: "'FILL' 1" }}>
                                                favorite
                                            </span>
                                        </div>
                                    </div>

                                    <button
                                        type="button"
                                        onClick={() => handleOpenChat(matchOverlay)}
                                        className="w-full py-2.5 rounded-xl bg-white text-zinc-950 font-bold text-xs hover:bg-zinc-200 transition-colors cursor-pointer"
                                    >
                                        {copy.sendMsg}
                                    </button>
                                    <button
                                        type="button"
                                        onClick={() => setMatchOverlay(null)}
                                        className="mt-2.5 text-xs text-zinc-400 hover:text-white font-medium cursor-pointer"
                                    >
                                        {copy.keepExploring}
                                    </button>
                                </div>
                            )}
                        </div>

                        {/* Bottom Navigation Bar */}
                        <div className={cn('px-2 py-2 border-t flex items-center justify-around shrink-0', sBorder, sBg)}>
                            {(
                                [
                                    { key: 'discover', icon: 'explore', label: copy.tabDiscover },
                                    { key: 'likes', icon: 'favorite', label: copy.tabLikes },
                                    { key: 'chats', icon: 'chat_bubble', label: copy.tabChats, dot: unreadChatDot },
                                    { key: 'profile', icon: 'person', label: copy.tabProfile },
                                ] as const
                            ).map((item) => {
                                const active = tab === item.key;
                                return (
                                    <button
                                        key={item.key}
                                        type="button"
                                        onClick={() => {
                                            setTab(item.key);
                                            if (item.key === 'chats') setUnreadChatDot(false);
                                        }}
                                        className={cn(
                                            'relative flex flex-col items-center gap-0.5 px-2.5 py-1 rounded-xl transition-colors cursor-pointer',
                                            active ? sText : sMuted
                                        )}
                                    >
                                        <span className="relative">
                                            <span
                                                className="material-symbols-outlined block"
                                                style={{ fontSize: 19, fontVariationSettings: active ? "'FILL' 1" : "'FILL' 0" }}
                                            >
                                                {item.icon}
                                            </span>
                                            {'dot' in item && item.dot && (
                                                <span className={cn('absolute -top-0.5 -right-1 w-2 h-2 rounded-full', isLight ? 'bg-black' : 'bg-white')} />
                                            )}
                                        </span>
                                        <span className={cn('text-[9px]', active ? 'font-bold' : 'font-medium')}>
                                            {item.label}
                                        </span>
                                    </button>
                                );
                            })}
                        </div>
                    </div>
                </div>
            </div>

            {/* Subtle caption & quick theme switch under phone */}
            <div className="mt-4 flex items-center gap-3 text-[11px] text-zinc-500">
                <span className="flex items-center gap-1.5">
                    <span className="w-1.5 h-1.5 rounded-full bg-emerald-400 animate-pulse" />
                    {copy.hint}
                </span>
                <div className="flex items-center p-0.5 rounded-lg bg-zinc-900 border border-white/10 text-[10px] font-semibold">
                    <button
                        type="button"
                        onClick={() => setIsLight(false)}
                        className={cn(
                            'px-2 py-0.5 rounded-md transition-colors cursor-pointer',
                            !isLight ? 'bg-white text-zinc-950' : 'text-zinc-400 hover:text-white'
                        )}
                    >
                        {copy.dark}
                    </button>
                    <button
                        type="button"
                        onClick={() => setIsLight(true)}
                        className={cn(
                            'px-2 py-0.5 rounded-md transition-colors cursor-pointer',
                            isLight ? 'bg-white text-zinc-950' : 'text-zinc-400 hover:text-white'
                        )}
                    >
                        {copy.light}
                    </button>
                </div>
            </div>
        </div>
    );
}
