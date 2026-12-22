import { useState } from 'react';
import {
  ShieldCheck,
  ClipboardList,
  FileImage,
  PackageSearch,
  Sparkles,
} from 'lucide-react';
import { supabase } from '../lib/supabase';

export default function AuthScreen({ onDemoEnter, onLiveSuccess }) {
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState('');

  async function handleLogin(e) {
    e.preventDefault();
    setError('');
    if (!email.trim() || !password) {
      setError('أدخل البريد الإلكتروني وكلمة المرور.');
      return;
    }

    setBusy(true);
    try {
      const { data, error: authError } = await supabase.auth.signInWithPassword({
        email: email.trim(),
        password,
      });
      if (authError) throw authError;

      // Verify staff membership when bmp_staff table exists
      const { data: staffRow, error: staffError } = await supabase
        .from('bmp_staff')
        .select('role, full_name, branch_id, active')
        .eq('user_id', data.user.id)
        .maybeSingle();

      if (staffError) {
        onLiveSuccess(data.user, {
          role: 'admin',
          full_name: data.user.email,
          warning:
            'تم تسجيل الدخول. طبّق ملف supabase/schema_and_rls.sql لتفعيل جدول الصلاحيات والروشتات.',
        });
        return;
      }

      if (!staffRow || !staffRow.active) {
        await supabase.auth.signOut();
        setError(
          'هذا الحساب غير مسجل كموظف/صيدلي معتمد في جدول bmp_staff. أضف حسابك في Supabase أو جرّب وضع المعاينة.',
        );
        return;
      }

      onLiveSuccess(data.user, staffRow);
    } catch (err) {
      setError(err.message || 'تعذر تسجيل الدخول. تأكد من صحة البيانات.');
    } finally {
      setBusy(false);
    }
  }

  return (
    <div className="auth-page">
      <section className="auth-hero">
        <div className="auth-brand">
          <div className="brand-mark">BMP</div>
          <div>
            <strong>BMP PHARMACIES</strong>
            <span>لوحة التحكم المركزية — عائلتك الثانية</span>
          </div>
        </div>

        <div className="auth-hero-copy">
          <h1>إدارة موحّدة لفرعي خسرو وحيدر في مكان واحد</h1>
          <p>
            تابع طلبات العملاء لحظة بلحظة، راجع صور الروشتات، اضبط الأسعار والمخزون
            لكل فرع، وأرسل إشعارات فورية إلى تطبيق العملاء عبر نفس قاعدة بيانات
            Supabase.
          </p>

          <div className="auth-feature-list">
            <div className="auth-feature">
              <div className="auth-feature-icon">
                <ClipboardList size={18} />
              </div>
              <span>معالجة الطلبات وتحديث الحالة والخصم والتوصيل</span>
            </div>
            <div className="auth-feature">
              <div className="auth-feature-icon">
                <FileImage size={18} />
              </div>
              <span>مراجعة الروشتات الطبية واعتماد الصرف والتكلفة</span>
            </div>
            <div className="auth-feature">
              <div className="auth-feature-icon">
                <PackageSearch size={18} />
              </div>
              <span>إدارة المنتجات والأسعار وتنبيهات نواقص المخزون</span>
            </div>
            <div className="auth-feature">
              <div className="auth-feature-icon">
                <ShieldCheck size={18} />
              </div>
              <span>صلاحيات آمنة محمية بسياسات RLS على Supabase</span>
            </div>
          </div>
        </div>

        <div style={{ fontSize: 12, color: 'rgba(255,255,255,0.55)' }}>
          © {new Date().getFullYear()} BMP Pharmacies — نظام إدارة الصيدليات
        </div>
      </section>

      <section className="auth-form-side">
        <div className="auth-card">
          <h2>تسجيل دخول الصيدلي / المدير</h2>
          <p className="subtitle">
            أدخل بيانات حسابك المعتمد في Supabase للاتصال المباشر.
          </p>

          <form onSubmit={handleLogin}>
            <div className="field">
              <label htmlFor="admin-email">البريد الإلكتروني</label>
              <input
                id="admin-email"
                type="email"
                className="input"
                placeholder="admin@bmp-pharmacies.com"
                value={email}
                onChange={(e) => setEmail(e.target.value)}
                autoComplete="email"
              />
            </div>

            <div className="field">
              <label htmlFor="admin-password">كلمة المرور</label>
              <input
                id="admin-password"
                type="password"
                className="input"
                placeholder="••••••••"
                value={password}
                onChange={(e) => setPassword(e.target.value)}
                autoComplete="current-password"
              />
            </div>

            {error && (
              <div className="notice error" style={{ marginBottom: 14 }}>
                {error}
              </div>
            )}

            <button
              type="submit"
              className="btn btn-primary btn-block"
              disabled={busy}
            >
              {busy ? 'جارٍ التحقق...' : 'دخول إلى لوحة التحكم'}
            </button>
          </form>

          <div className="auth-divider">أو</div>

          <button
            type="button"
            className="btn btn-gold btn-block"
            onClick={onDemoEnter}
          >
            <Sparkles size={16} />
            فتح وضع المعاينة التجريبي فورًا
          </button>
        </div>
      </section>
    </div>
  );
}
