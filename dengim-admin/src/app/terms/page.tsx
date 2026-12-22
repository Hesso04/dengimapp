'use client';

import { useState } from 'react';
import Link from 'next/link';
import Image from 'next/image';

export default function TermsPage() {
    const [lang, setLang] = useState<'tr' | 'en'>('tr');

    const texts = {
        tr: {
            title: 'Kullanım Koşulları',
            subtitle: 'Dengim v1.3.7 ve Sonrası İçin Geçerlidir',
            back: 'Ana Sayfaya Dön',
            lastUpdated: 'Son Güncelleme',
            lastUpdatedDate: '21 Aralık 2026',
            sections: [
                {
                    title: '1. Şartların Kabulü',
                    content:
                        'Dengim uygulamasını indirerek, üye olarak veya kullanarak bu kullanım koşullarını ve topluluk kurallarını kabul etmiş sayılırsınız. 18 yaşından küçüklerin uygulamayı kullanması kesinlikle yasaktır.',
                },
                {
                    title: '2. Kullanıcı Yükümlülükleri ve Hesap Güvenliği',
                    content:
                        'Kullanıcılar sahte profil oluşturmamayı, sesli ve yazılı görüşmelerde diğer kullanıcılara taciz, küfür veya hakaret içeren söylemlerde bulunmamayı taahhüt eder. Mavi Tik doğrulama sistemini manipüle etmeye çalışmak hesap kapatma sebebidir.',
                },
                {
                    title: '3. İletişim ve Moderasyon Kuralları',
                    content:
                        'Uygulama içerisinde telif hakkı ihlali yapan, yasa dışı veya topluluk huzurunu bozan içeriklerin paylaşılması kesinlikle yasaktır. Moderatörler ve otomatik moderasyon kuralları ihlal durumunda hesabı askıya alma veya kalıcı olarak kapatma hakkına sahiptir.',
                },
                {
                    title: '4. Sorumluluk Sınırlandırması',
                    content:
                        'Dengim, kullanıcılar arasındaki görüşmelerin içeriğinden, gerçek hayattaki buluşmalardan veya kullanıcıların bireysel beyanlarından doğabilecek zararlardan hukuki olarak sorumlu tutulamaz.',
                },
            ],
        },
        en: {
            title: 'Terms of Service',
            subtitle: 'Effective for Dengim v1.3.7 and above',
            back: 'Back to Home',
            lastUpdated: 'Last Updated',
            lastUpdatedDate: 'December 21, 2026',
            sections: [
                {
                    title: '1. Acceptance of Terms',
                    content:
                        'By downloading, registering, or using Dengim, you agree to these terms of service and community guidelines. Users must be at least 18 years old.',
                },
                {
                    title: '2. User Obligations and Account Security',
                    content:
                        'Users agree not to create fake profiles or engage in harassment, profanity, or abusive behavior. Manipulating Blue Tick verification results in permanent account termination.',
                },
                {
                    title: '3. Communication and Moderation Rules',
                    content:
                        'Sharing unlawful, copyrighted, or abusive material is strictly prohibited. Moderators and automated safety rules reserve the right to suspend or ban violating accounts.',
                },
                {
                    title: '4. Limitation of Liability',
                    content:
                        'Dengim cannot be held legally liable for user-generated content or offline encounters.',
                },
            ],
        },
    };

    const currentText = texts[lang];

    return (
        <div className="min-h-screen bg-[#09090B] font-display text-zinc-100">
            <header className="fixed top-0 left-0 right-0 z-50 bg-[#09090B]/85 backdrop-blur-xl border-b border-white/[0.07]">
                <div className="max-w-4xl mx-auto px-5 sm:px-6 h-16 flex items-center justify-between">
                    <Link href="/" className="flex items-center gap-2.5">
                        <div className="w-7 h-7 rounded-lg overflow-hidden border border-white/15 bg-zinc-900">
                            <Image src="/logo.png" alt="Dengim" width={28} height={28} className="object-cover" />
                        </div>
                        <span className="text-sm font-extrabold tracking-[0.14em] text-white">DENGİM</span>
                    </Link>

                    <div className="flex items-center gap-4">
                        <div className="flex bg-zinc-900 rounded-lg p-0.5 border border-white/10 text-[11px] font-semibold">
                            <button
                                type="button"
                                onClick={() => setLang('tr')}
                                className={`px-2.5 py-1 rounded-md transition-colors cursor-pointer ${
                                    lang === 'tr' ? 'bg-white text-zinc-950' : 'text-zinc-400 hover:text-white'
                                }`}
                            >
                                TR
                            </button>
                            <button
                                type="button"
                                onClick={() => setLang('en')}
                                className={`px-2.5 py-1 rounded-md transition-colors cursor-pointer ${
                                    lang === 'en' ? 'bg-white text-zinc-950' : 'text-zinc-400 hover:text-white'
                                }`}
                            >
                                EN
                            </button>
                        </div>

                        <Link href="/" className="text-xs font-medium text-zinc-400 hover:text-white transition-colors">
                            {currentText.back}
                        </Link>
                    </div>
                </div>
            </header>

            <main className="pt-28 pb-20 px-5 sm:px-6 max-w-4xl mx-auto">
                <div className="bg-[#111114] border border-white/[0.08] p-7 sm:p-11 rounded-3xl">
                    <h1 className="text-3xl sm:text-4xl font-bold tracking-tight text-white mb-2">
                        {currentText.title}
                    </h1>
                    <p className="text-zinc-500 text-sm font-medium mb-10">{currentText.subtitle}</p>

                    <div className="space-y-8">
                        {currentText.sections.map((section, index) => (
                            <section key={index} className="space-y-2.5">
                                <h2 className="text-base sm:text-lg font-semibold text-white border-l-2 border-white/30 pl-3.5">
                                    {section.title}
                                </h2>
                                <p className="text-zinc-400 leading-relaxed text-sm pl-4">{section.content}</p>
                            </section>
                        ))}
                    </div>

                    <div className="border-t border-white/[0.07] mt-10 pt-6 flex flex-col sm:flex-row sm:items-center justify-between gap-2 text-xs text-zinc-500">
                        <span>
                            {currentText.lastUpdated}: {currentText.lastUpdatedDate}
                        </span>
                        <a href="mailto:destek@dengim.app" className="hover:text-white transition-colors">
                            destek@dengim.app
                        </a>
                    </div>
                </div>
            </main>
        </div>
    );
}
