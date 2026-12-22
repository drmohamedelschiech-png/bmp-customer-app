import { useState } from 'react';
import { BellRing, MapPin, Phone, Send, Database, Copy, Check } from 'lucide-react';
import { formatDateTime } from '../lib/supabase';

const ADMIN_SQL_SNIPPET = `-- أضف حسابك كمدير في Supabase SQL Editor بعد تشغيل supabase/schema_and_rls.sql
insert into public.bmp_staff (user_id, email, full_name, role, active)
select id, email, 'مدير صيدليات BMP', 'admin', true
from auth.users
where email = 'YOUR_EMAIL@example.com'
on conflict (user_id) do update set role = 'admin', active = true;`;

export default function BranchesNotificationsSection({
  branches,
  notifications,
  onSendNotification,
}) {
  const [title, setTitle] = useState('');
  const [body, setBody] = useState('');
  const [sending, setSending] = useState(false);
  const [copied, setCopied] = useState(false);

  async function handleSend(e) {
    e.preventDefault();
    if (!title.trim() || !body.trim()) return;
    setSending(true);
    try {
      await onSendNotification({ title: title.trim(), body: body.trim() });
      setTitle('');
      setBody('');
    } finally {
      setSending(false);
    }
  }

  function handleCopy() {
    navigator.clipboard?.writeText(ADMIN_SQL_SNIPPET).then(() => {
      setCopied(true);
      setTimeout(() => setCopied(false), 1800);
    });
  }

  return (
    <>
      <section className="two-col">
        <div className="card">
          <div className="card-header">
            <div>
              <h2>إرسال إشعار لتطبيق العملاء</h2>
              <p>يظهر مباشرةً في جرس الإشعارات بالصفحة الرئيسية</p>
            </div>
            <BellRing size={19} style={{ color: 'var(--gold-dark)' }} />
          </div>

          <form onSubmit={handleSend}>
            <div className="field">
              <label htmlFor="notif-title">عنوان الإشعار</label>
              <input
                id="notif-title"
                type="text"
                className="input"
                required
                placeholder="مثال: عرض خاص على الفيتامينات هذا الأسبوع"
                value={title}
                onChange={(e) => setTitle(e.target.value)}
              />
            </div>

            <div className="field">
              <label htmlFor="notif-body">نص الإشعار</label>
              <textarea
                id="notif-body"
                className="textarea"
                required
                placeholder="اكتب التفاصيل التي ستظهر للعميل..."
                value={body}
                onChange={(e) => setBody(e.target.value)}
              />
            </div>

            <button type="submit" className="btn btn-primary" disabled={sending}>
              <Send size={15} />
              {sending ? 'جارٍ الإرسال...' : 'إرسال الإشعار الآن'}
            </button>
          </form>
        </div>

        <div className="card">
          <div className="card-header">
            <div>
              <h2>الفروع النشطة</h2>
              <p>بيانات فروع صيدليات BMP المرتبطة بالتطبيق</p>
            </div>
          </div>

          <div className="branch-compare">
            {branches.map((b) => (
              <div className="branch-meter" key={b.id}>
                <div className="branch-meter-top">
                  <span>فرع {b.name}</span>
                  <span className={`badge ${b.active !== false ? 'success' : 'neutral'}`}>
                    {b.active !== false ? 'نشط' : 'مغلق'}
                  </span>
                </div>
                <div style={{ display: 'flex', gap: 8, fontSize: 12, color: 'var(--text-muted)' }}>
                  <MapPin size={14} style={{ color: 'var(--gold-dark)', flexShrink: 0 }} />
                  <span>{b.address || `كود الفرع: ${b.code}`}</span>
                </div>
                {b.phone && (
                  <div style={{ display: 'flex', gap: 8, fontSize: 12, color: 'var(--text-muted)' }}>
                    <Phone size={14} style={{ color: 'var(--gold-dark)', flexShrink: 0 }} />
                    <a
                      href={`https://wa.me/${b.phone}`}
                      target="_blank"
                      rel="noreferrer"
                      className="tabular"
                      style={{ color: 'var(--navy)', fontWeight: 700, textDecoration: 'none' }}
                    >
                      واتساب: {b.phone}
                    </a>
                  </div>
                )}
              </div>
            ))}
          </div>
        </div>
      </section>

      <section className="card">
        <div className="card-header">
          <div>
            <h2>أحدث الإشعارات المرسلة</h2>
            <p>سجل الإشعارات المسجلة في جدول notifications</p>
          </div>
        </div>

        <div className="table-wrap">
          <table>
            <thead>
              <tr>
                <th>العنوان</th>
                <th>المحتوى</th>
                <th>الحالة</th>
                <th>وقت الإرسال</th>
              </tr>
            </thead>
            <tbody>
              {notifications.map((n) => (
                <tr key={n.id}>
                  <td>
                    <strong style={{ color: 'var(--navy)' }}>{n.title}</strong>
                  </td>
                  <td style={{ color: 'var(--text-muted)' }}>{n.body}</td>
                  <td>
                    {n.read_at ? (
                      <span className="badge success">مقروء</span>
                    ) : (
                      <span className="badge warning">غير مقروء</span>
                    )}
                  </td>
                  <td style={{ color: 'var(--text-muted)' }}>
                    {formatDateTime(n.created_at)}
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
          {notifications.length === 0 && (
            <div className="empty-state">لا توجد إشعارات مسجلة بعد.</div>
          )}
        </div>
      </section>

      <section className="card">
        <div className="card-header">
          <div>
            <h2>تفعيل الصلاحيات الكاملة في Supabase</h2>
            <p>شغّل ملف supabase/schema_and_rls.sql ثم نفّذ هذا الأمر لترقية حسابك إلى Admin</p>
          </div>
          <div style={{ display: 'flex', alignItems: 'center', gap: 8 }}>
            <Database size={17} style={{ color: 'var(--gold-dark)' }} />
            <button type="button" className="btn btn-outline btn-sm" onClick={handleCopy}>
              {copied ? <Check size={14} /> : <Copy size={14} />}
              {copied ? 'تم النسخ' : 'نسخ SQL'}
            </button>
          </div>
        </div>
        <pre className="code-block">{ADMIN_SQL_SNIPPET}</pre>
      </section>
    </>
  );
}
