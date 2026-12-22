import { createClient } from '@supabase/supabase-js';

export const SUPABASE_URL =
  import.meta.env.VITE_SUPABASE_URL || 'https://pcciigoxnwvdwxeruoln.supabase.co';

export const SUPABASE_KEY =
  import.meta.env.VITE_SUPABASE_PUBLISHABLE_KEY ||
  import.meta.env.VITE_SUPABASE_ANON_KEY ||
  'sb_publishable_C3CkIlaOzKc0l0bMrCQQow_9RZp63ku';

export const supabase = createClient(SUPABASE_URL, SUPABASE_KEY, {
  auth: {
    persistSession: true,
    autoRefreshToken: true,
  },
});

export const BRANCH_META = [
  {
    id: 'a81d9398-b82c-46b4-ba48-feebc0865e16',
    name: 'خسرو',
    code: 'KHOSRO',
    whatsapp: '201055595481',
    address: 'فرع خسرو — صيدليات BMP',
  },
  {
    id: 'a69061cf-d605-4a61-8889-2fdd06e1587e',
    name: 'حيدر',
    code: 'HAIDAR',
    whatsapp: '201550080997',
    address: 'فرع حيدر — صيدليات BMP',
  },
];

export const ORDER_STATUS_META = {
  pending: { label: 'قيد المراجعة', tone: 'warning' },
  confirmed: { label: 'تم التأكيد', tone: 'info' },
  processing: { label: 'جارٍ التجهيز', tone: 'info' },
  ready: { label: 'جاهز للاستلام', tone: 'accent' },
  out_for_delivery: { label: 'خرج للتوصيل', tone: 'accent' },
  completed: { label: 'مكتمل', tone: 'success' },
  cancelled: { label: 'ملغي', tone: 'danger' },
};

export const RX_STATUS_META = {
  pending: { label: 'بانتظار المراجعة', tone: 'warning' },
  reviewing: { label: 'جارٍ المراجعة', tone: 'info' },
  approved: { label: 'تمت الموافقة', tone: 'success' },
  prepared: { label: 'تم التجهيز', tone: 'accent' },
  rejected: { label: 'مرفوضة', tone: 'danger' },
};

export function formatCurrency(value) {
  const num = Number(value) || 0;
  return `${num.toLocaleString('ar-EG', {
    minimumFractionDigits: 0,
    maximumFractionDigits: 2,
  })} ج.م`;
}

export function formatDateTime(value) {
  if (!value) return '—';
  const d = new Date(value);
  if (Number.isNaN(d.getTime())) return '—';
  return d.toLocaleString('ar-EG', {
    day: '2-digit',
    month: 'short',
    hour: '2-digit',
    minute: '2-digit',
  });
}
