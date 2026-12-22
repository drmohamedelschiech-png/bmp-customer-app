import { useState } from 'react';
import { FileImage, Phone, X, CheckCircle2, XCircle } from 'lucide-react';
import {
  RX_STATUS_META,
  formatCurrency,
  formatDateTime,
} from '../lib/supabase';

export default function PrescriptionsSection({
  prescriptions,
  branches,
  selectedBranch,
  onReview,
}) {
  const [statusFilter, setStatusFilter] = useState('all');
  const [activeRx, setActiveRx] = useState(null);

  const getBranchName = (id) =>
    branches.find((b) => b.id === id)?.name || 'فرع BMP';

  const filtered = prescriptions.filter((rx) => {
    if (selectedBranch !== 'all' && rx.branch_id !== selectedBranch) return false;
    if (statusFilter !== 'all' && rx.status !== statusFilter) return false;
    return true;
  });

  return (
    <>
      <div className="toolbar">
        <div className="filter-pills">
          {[
            { key: 'all', label: 'الكل' },
            { key: 'pending', label: 'بانتظار المراجعة' },
            { key: 'reviewing', label: 'جارٍ المراجعة' },
            { key: 'approved', label: 'تمت الموافقة' },
            { key: 'prepared', label: 'تم التجهيز' },
            { key: 'rejected', label: 'مرفوضة' },
          ].map((opt) => (
            <button
              key={opt.key}
              type="button"
              className={`pill-btn ${statusFilter === opt.key ? 'active' : ''}`}
              onClick={() => setStatusFilter(opt.key)}
            >
              {opt.label}
            </button>
          ))}
        </div>
      </div>

      {filtered.length === 0 ? (
        <div className="card empty-state">
          لا توجد روشتات مطابقة حاليًا.
        </div>
      ) : (
        <div className="rx-grid">
          {filtered.map((rx) => {
            const meta = RX_STATUS_META[rx.status] || {
              label: rx.status,
              tone: 'neutral',
            };
            return (
              <article className="rx-card" key={rx.id}>
                <div className="rx-preview">
                  {rx.signed_url ? (
                    <img src={rx.signed_url} alt="صورة روشتة طبية" />
                  ) : (
                    <>
                      <FileImage size={38} />
                      <span style={{ fontSize: 12, fontWeight: 700, color: 'var(--navy)' }}>
                        {rx.preview_label || 'صورة روشتة مرفوعة'}
                      </span>
                    </>
                  )}
                </div>

                <div className="rx-body">
                  <div className="rx-meta">
                    <span className={`badge ${meta.tone}`}>{meta.label}</span>
                    <span style={{ fontSize: 11, color: 'var(--text-muted)' }}>
                      فرع {getBranchName(rx.branch_id)}
                    </span>
                  </div>

                  <div style={{ display: 'flex', alignItems: 'center', gap: 6, fontSize: 13 }}>
                    <Phone size={14} style={{ color: 'var(--gold-dark)' }} />
                    <strong className="tabular">{rx.customer_phone || 'غير مسجل'}</strong>
                  </div>

                  {rx.notes && (
                    <p style={{ margin: 0, fontSize: 12, color: 'var(--text-muted)', lineHeight: 1.6 }}>
                      {rx.notes}
                    </p>
                  )}

                  {rx.quoted_total != null && (
                    <div style={{ fontSize: 13, fontWeight: 800, color: 'var(--success)' }}>
                      التكلفة المقدرة: {formatCurrency(rx.quoted_total)}
                    </div>
                  )}

                  <div
                    style={{
                      marginTop: 'auto',
                      paddingTop: 10,
                      borderTop: '1px solid var(--border)',
                      display: 'flex',
                      alignItems: 'center',
                      justifyContent: 'space-between',
                      gap: 8,
                    }}
                  >
                    <span style={{ fontSize: 11, color: 'var(--text-soft)' }}>
                      {formatDateTime(rx.created_at)}
                    </span>
                    <button
                      type="button"
                      className="btn btn-primary btn-sm"
                      onClick={() => setActiveRx(rx)}
                    >
                      مراجعة الصيدلي
                    </button>
                  </div>
                </div>
              </article>
            );
          })}
        </div>
      )}

      {activeRx && (
        <RxReviewModal
          rx={activeRx}
          branchName={getBranchName(activeRx.branch_id)}
          onClose={() => setActiveRx(null)}
          onSubmit={onReview}
        />
      )}
    </>
  );
}

function RxReviewModal({ rx, branchName, onClose, onSubmit }) {
  const [status, setStatus] = useState(rx.status === 'pending' ? 'approved' : rx.status);
  const [quotedTotal, setQuotedTotal] = useState(
    rx.quoted_total == null ? '' : String(rx.quoted_total),
  );
  const [pharmacistNotes, setPharmacistNotes] = useState(rx.pharmacist_notes || '');
  const [saving, setSaving] = useState(false);

  async function save(nextStatus) {
    setSaving(true);
    try {
      await onSubmit(rx.id, {
        status: nextStatus || status,
        quoted_total: quotedTotal === '' ? null : Number(quotedTotal),
        pharmacist_notes: pharmacistNotes,
      });
      onClose();
    } finally {
      setSaving(false);
    }
  }

  return (
    <div className="modal-backdrop" onClick={onClose}>
      <div className="modal" onClick={(e) => e.stopPropagation()}>
        <div className="modal-header">
          <div>
            <h2>مراجعة روشتة — فرع {branchName}</h2>
            <span style={{ fontSize: 12, color: 'var(--text-muted)' }}>
              هاتف العميل: {rx.customer_phone || 'غير مسجل'}
            </span>
          </div>
          <button type="button" className="btn btn-outline btn-sm" onClick={onClose}>
            <X size={16} />
          </button>
        </div>

        <div
          className="rx-preview"
          style={{ height: 220, borderRadius: 14, border: '1px solid var(--border)', marginBottom: 16 }}
        >
          {rx.signed_url ? (
            <img src={rx.signed_url} alt="صورة روشتة طبية" />
          ) : (
            <>
              <FileImage size={48} />
              <strong style={{ color: 'var(--navy)' }}>
                {rx.preview_label || 'صورة الروشتة المرفوعة'}
              </strong>
              <span style={{ fontSize: 11, color: 'var(--text-muted)' }}>
                في الوضع المباشر تُعرض الصورة الآمنة عبر Signed URL من Supabase Storage
              </span>
            </>
          )}
        </div>

        {rx.notes && (
          <div className="notice info" style={{ marginBottom: 14 }}>
            <strong>ملاحظة العميل:</strong> {rx.notes}
          </div>
        )}

        <div className="form-row">
          <div className="field">
            <label htmlFor="rx-status">حالة المراجعة</label>
            <select
              id="rx-status"
              className="select"
              value={status}
              onChange={(e) => setStatus(e.target.value)}
            >
              {Object.entries(RX_STATUS_META).map(([key, meta]) => (
                <option key={key} value={key}>
                  {meta.label}
                </option>
              ))}
            </select>
          </div>
          <div className="field">
            <label htmlFor="rx-total">التكلفة التقديرية (ج.م)</label>
            <input
              id="rx-total"
              type="number"
              min="0"
              step="0.5"
              className="input tabular"
              placeholder="مثال: 245"
              value={quotedTotal}
              onChange={(e) => setQuotedTotal(e.target.value)}
            />
          </div>
        </div>

        <div className="field">
          <label htmlFor="rx-notes">رد وملاحظات الصيدلي</label>
          <textarea
            id="rx-notes"
            className="textarea"
            value={pharmacistNotes}
            onChange={(e) => setPharmacistNotes(e.target.value)}
            placeholder="مثال: الأصناف متوفرة بالكامل أو اسم البديل العلمي..."
          />
        </div>

        <div style={{ display: 'flex', gap: 10, justifyContent: 'flex-end', flexWrap: 'wrap' }}>
          <button
            type="button"
            className="btn btn-danger"
            disabled={saving}
            onClick={() => save('rejected')}
          >
            <XCircle size={16} />
            رفض
          </button>
          <button
            type="button"
            className="btn btn-primary"
            disabled={saving}
            onClick={() => save(status)}
          >
            <CheckCircle2 size={16} />
            {saving ? 'جارٍ الحفظ...' : 'حفظ المراجعة'}
          </button>
        </div>
      </div>
    </div>
  );
}
