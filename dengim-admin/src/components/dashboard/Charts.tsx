'use client';

import {
    LineChart,
    Line,
    AreaChart,
    Area,
    BarChart,
    Bar,
    PieChart,
    Pie,
    Cell,
    XAxis,
    YAxis,
    CartesianGrid,
    Tooltip,
    ResponsiveContainer,
    Legend,
} from 'recharts';

const CustomTooltip = ({
    active,
    payload,
    label,
}: {
    active?: boolean;
    payload?: unknown[];
    label?: string;
}) => {
    if (active && payload && payload.length) {
        const first = payload[0] as { value?: number; name?: string };
        return (
            <div className="bg-zinc-950/95 backdrop-blur-md px-3 py-2 rounded-xl border border-white/15 shadow-2xl">
                {label && <p className="text-[11px] text-zinc-400 mb-0.5">{label}</p>}
                <p className="text-sm font-bold text-white tabular-nums">
                    {first?.value?.toLocaleString('tr-TR')}
                </p>
            </div>
        );
    }
    return null;
};

interface AreaChartProps {
    data: { date: string; value: number }[];
    color?: string;
    height?: number;
}

export function GrowthChart({ data, color = '#f4f4f5', height = 280 }: AreaChartProps) {
    if (!data || data.length === 0) {
        return (
            <div className="h-full min-h-[200px] flex items-center justify-center text-xs text-zinc-500">
                Veri bulunamadı
            </div>
        );
    }

    return (
        <ResponsiveContainer width="100%" height={height}>
            <AreaChart data={data} margin={{ top: 10, right: 12, left: -12, bottom: 0 }}>
                <defs>
                    <linearGradient id="dengimMonoArea" x1="0" y1="0" x2="0" y2="1">
                        <stop offset="5%" stopColor={color} stopOpacity={0.22} />
                        <stop offset="95%" stopColor={color} stopOpacity={0.0} />
                    </linearGradient>
                </defs>
                <CartesianGrid strokeDasharray="3 3" stroke="rgba(255,255,255,0.06)" vertical={false} />
                <XAxis
                    dataKey="date"
                    stroke="rgba(255,255,255,0.35)"
                    tickLine={false}
                    axisLine={false}
                    fontSize={11}
                    tickFormatter={(value) => {
                        if (!value) return '';
                        const dateObj = new Date(value);
                        return isNaN(dateObj.getTime())
                            ? value
                            : dateObj.toLocaleDateString('tr-TR', { day: 'numeric', month: 'short' });
                    }}
                />
                <YAxis
                    stroke="rgba(255,255,255,0.3)"
                    tickLine={false}
                    axisLine={false}
                    fontSize={11}
                    tickFormatter={(value) => (value >= 1000 ? `${(value / 1000).toFixed(0)}K` : value)}
                />
                <Tooltip content={<CustomTooltip />} />
                <Area
                    type="monotone"
                    dataKey="value"
                    stroke={color}
                    strokeWidth={2}
                    fillOpacity={1}
                    fill="url(#dengimMonoArea)"
                />
            </AreaChart>
        </ResponsiveContainer>
    );
}

interface DonutChartProps {
    data: { name: string; value: number; color: string }[];
    centerValue?: string;
    centerLabel?: string;
    height?: number;
}

export function DonutChart({ data, centerValue, centerLabel, height = 220 }: DonutChartProps) {
    const total = data.reduce((sum, item) => sum + (item.value || 0), 0);

    if (!data || data.length === 0 || total === 0) {
        return (
            <div className="h-full min-h-[200px] flex items-center justify-center text-xs text-zinc-500">
                Veri bulunamadı
            </div>
        );
    }

    return (
        <div className="flex flex-col gap-4">
            <div className="relative">
                <ResponsiveContainer width="100%" height={height}>
                    <PieChart>
                        <Pie
                            data={data}
                            cx="50%"
                            cy="50%"
                            innerRadius={62}
                            outerRadius={84}
                            paddingAngle={3}
                            stroke="none"
                            dataKey="value"
                        >
                            {data.map((entry, index) => (
                                <Cell key={`cell-${index}`} fill={entry.color} />
                            ))}
                        </Pie>
                        <Tooltip content={<CustomTooltip />} />
                    </PieChart>
                </ResponsiveContainer>
                <div className="pointer-events-none absolute inset-0 flex flex-col items-center justify-center">
                    <p className="text-[10px] text-zinc-500 uppercase tracking-widest">
                        {centerLabel || 'Toplam'}
                    </p>
                    <p className="text-2xl font-bold text-white tabular-nums">
                        {centerValue ?? total.toLocaleString('tr-TR')}
                    </p>
                </div>
            </div>

            <div className="grid grid-cols-2 gap-2.5">
                {data.map((item) => {
                    const pct = total > 0 ? ((item.value / total) * 100).toFixed(1) : '0.0';
                    return (
                        <div
                            key={item.name}
                            className="flex items-center justify-between px-3 py-2 rounded-xl bg-white/[0.03] border border-white/[0.06]"
                        >
                            <div className="flex items-center gap-2 min-w-0">
                                <span
                                    className="w-2.5 h-2.5 rounded-full shrink-0"
                                    style={{ backgroundColor: item.color }}
                                />
                                <span className="text-xs font-medium text-zinc-300 truncate">{item.name}</span>
                            </div>
                            <span className="text-xs font-bold text-white tabular-nums ml-2">{pct}%</span>
                        </div>
                    );
                })}
            </div>
        </div>
    );
}

interface BarChartProps {
    data: { name: string; value: number }[];
    color?: string;
    height?: number;
}

export function HorizontalBarChart({ data, color = '#f4f4f5', height = 200 }: BarChartProps) {
    if (!data || data.length === 0) {
        return (
            <div className="h-full min-h-[160px] flex items-center justify-center text-xs text-zinc-500">
                Veri bulunamadı
            </div>
        );
    }

    return (
        <ResponsiveContainer width="100%" height={height}>
            <BarChart data={data} layout="vertical" margin={{ top: 0, right: 20, left: 0, bottom: 0 }}>
                <CartesianGrid strokeDasharray="3 3" stroke="rgba(255,255,255,0.06)" horizontal={false} />
                <XAxis
                    type="number"
                    stroke="rgba(255,255,255,0.3)"
                    tickLine={false}
                    axisLine={false}
                    fontSize={10}
                    tickFormatter={(value) => `${value}%`}
                />
                <YAxis
                    type="category"
                    dataKey="name"
                    stroke="rgba(255,255,255,0.4)"
                    tickLine={false}
                    axisLine={false}
                    fontSize={11}
                    width={64}
                />
                <Tooltip content={<CustomTooltip />} />
                <Bar dataKey="value" fill={color} radius={[0, 6, 6, 0]} />
            </BarChart>
        </ResponsiveContainer>
    );
}

interface MultiLineChartProps {
    data: { date: string; users: number; revenue: number }[];
    height?: number;
}

export function MultiLineChart({ data, height = 256 }: MultiLineChartProps) {
    if (!data || data.length === 0) {
        return (
            <div className="h-full min-h-[200px] flex items-center justify-center text-xs text-zinc-500">
                Veri bulunamadı
            </div>
        );
    }

    return (
        <ResponsiveContainer width="100%" height={height}>
            <LineChart data={data} margin={{ top: 10, right: 12, left: -12, bottom: 0 }}>
                <CartesianGrid strokeDasharray="3 3" stroke="rgba(255,255,255,0.06)" vertical={false} />
                <XAxis
                    dataKey="date"
                    stroke="rgba(255,255,255,0.35)"
                    tickLine={false}
                    axisLine={false}
                    fontSize={10}
                    tickFormatter={(value) =>
                        new Date(value).toLocaleDateString('tr-TR', { day: 'numeric', month: 'short' })
                    }
                />
                <YAxis stroke="rgba(255,255,255,0.3)" tickLine={false} axisLine={false} fontSize={10} />
                <Tooltip content={<CustomTooltip />} />
                <Legend
                    wrapperStyle={{ paddingTop: 16 }}
                    formatter={(value) => <span className="text-xs text-zinc-400">{value}</span>}
                />
                <Line
                    type="monotone"
                    dataKey="users"
                    name="Kullanıcılar"
                    stroke="#f4f4f5"
                    strokeWidth={2}
                    dot={{ r: 3, fill: '#f4f4f5' }}
                    activeDot={{ r: 5 }}
                />
                <Line
                    type="monotone"
                    dataKey="revenue"
                    name="Gelir"
                    stroke="#71717a"
                    strokeWidth={2}
                    dot={{ r: 3, fill: '#71717a' }}
                    activeDot={{ r: 5 }}
                />
            </LineChart>
        </ResponsiveContainer>
    );
}

interface ChartLegendProps {
    items: { label: string; color: string; value?: string }[];
}

export function ChartLegend({ items }: ChartLegendProps) {
    return (
        <div className="flex flex-wrap gap-4 mt-4">
            {items.map((item, i) => (
                <div key={i} className="flex items-center gap-2">
                    <span
                        className="w-2.5 h-2.5 rounded-full"
                        style={{ backgroundColor: item.color }}
                    />
                    <span className="text-xs text-zinc-400">{item.label}</span>
                    {item.value && <span className="text-xs font-bold text-white">{item.value}</span>}
                </div>
            ))}
        </div>
    );
}
