import { useMemo, useState } from 'react';
import { Search, X, MapPin, Phone, CreditCard } from 'lucide-react';
import {
  ORDER_STATUS_META,
  formatCurrency,
  formatDateTime,
} from '../lib/supabase';

const STATUS_OPTIONS = [
  { key: 'all', label: 'الكل' },
  { key: 'pending', label: 'قيد المراجعة' },
  { key: 'confirmed', label: 'تم التأكيد' },
  { key: 'processing', label: 'جارٍ التجهيز' },
  { key: 'ready', label: 'جاهز' },
  { key: 'out_for_delivery', label: 'خرج للتوصيل' },
  { key: 'completed', label: 'مكتمل' },
  { key: 'cancelled', label: 'ملغي' },
];

export default function OrdersSection({
  orders,
  branches,
  selectedBranch,
  activeOrder,
  onSelectOrder,
  onUpdateOrder,
}) {
  const [search, setSearch] = useState('');
  const [statusFilter, setStatusFilter] = useState('all');

  const getBranchName = (id) =>
    branches.find((b) => b.id === id)?.name || 'فرع BMP';

  const filtered = useMemo(() => {
    const q = search.trim().toLowerCase();
    return orders.filter((o) => {
      if (selectedBranch !== 'all' && o.branch_id !== selectedBranch) {
        return false;
      }
      if (statusFilter !== 'all' && o.status !== statusFilter) {
        return false;
      }
      if (!q) return true;
      return (
        `${o.order_number || ''}`.toLowerCase().includes(q) ||
        `${o.customer_name || ''}`.toLowerCase().includes(q) ||
        `${o.customer_phone || ''}`.toLowerCase().includes(q) ||
        `${o.delivery_address || ''}`.toLowerCase().includes(q)
      );
    });
  }, [orders, selectedBranch, statusFilter, search]);

  return (
    <>
      <section className="card">
        <div className="toolbar" style={{ marginBottom: 14 }}>
          <div className="search-box">
            <Search size={16} />
            <input
              type="text"
              className="input"
              placeholder="ابحث برقم الطلب أو العميل أو العنوان..."
              value={search}
              onChange={(e) => setSearch(e.target.value)}
            />
          </div>

          <div className="filter-pills">
            {STATUS_OPTIONS.map((opt) => (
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

        <div className="table-wrap">
          <table>
            <thead>
              <tr>
                <th>رقم الطلب</th>
                <th>العميل</th>
                <th>الفرع</th>
                <th>الأصناف</th>
                <th>الاستلام</th>
                <th>الدفع</th>
                <th>الإجمالي</th>
                <th>الحالة</th>
                <th>الوقت</th>
              </tr>
            </thead>
            <tbody>
              {filtered.map((order) => {
                const meta = ORDER_STATUS_META[order.status] || {
                  label: order.status,
                  tone: 'neutral',
                };
                return (
                  <tr
                    key={order.id}
                    className="row-clickable"
                    onClick={() => onSelectOrder(order)}
                  >
                    <td>
                      <strong className="tabular">
                        {order.order_number || order.id}
                      </strong>
                    </td>
                    <td>
                      <div style={{ fontWeight: 700 }}>
                        {order.customer_name || 'عميل BMP'}
                      </div>
                      {order.customer_phone && (
                        <div style={{ fontSize: 11, color: 'var(--text-muted)' }}>
                          {order.customer_phone}
                        </div>
                      )}
                    </td>
                    <td>{getBranchName(order.branch_id)}</td>
                    <td className="tabular">{(order.items || []).length} صنف</td>
                    <td>
                      {order.fulfillment === 'pickup' ? 'استلام بالفرع' : 'توصيل'}
                    </td>
                    <td>
                      {order.payment_method === 'electronic' ? 'إلكتروني' : 'نقدي'}
                    </td>
                    <td className="tabular">
                      <strong>{formatCurrency(order.total)}</strong>
                    </td>
                    <td>
                      <span className={`badge ${meta.tone}`}>{meta.label}</span>
                    </td>
                    <td style={{ color: 'var(--text-muted)' }}>
                      {formatDateTime(order.created_at)}
                    </td>
                  </tr>
                );
              })}
            </tbody>
          </table>
          {filtered.length === 0 && (
            <div className="empty-state">لا توجد طلبات مطابقة لخيارات البحث.</div>
          )}
        </div>
      </section>

      {activeOrder && (
        <OrderModal
          order={activeOrder}
          branchName={getBranchName(activeOrder.branch_id)}
          onClose={() => onSelectOrder(null)}
          onSave={onUpdateOrder}
        />
      )}
    </>
  );
}

function OrderModal({ order, branchName, onClose, onSave }) {
  const [status, setStatus] = useState(order.status || 'pending');
  const [discount, setDiscount] = useState(String(order.discount ?? 0));
  const [deliveryFee, setDeliveryFee] = useState(String(order.delivery_fee ?? 0));
  const [notes, setNotes] = useState(order.notes || '');
  const [saving, setSaving] = useState(false);

  const subtotal = Number(order.subtotal) || 0;
  const computedTotal = Math.max(
    0,
    subtotal - (Number(discount) || 0) + (Number(deliveryFee) || 0),
  );

  async function handleSave(e) {
    e.preventDefault();
    setSaving(true);
    try {
      await onSave(order.id, {
        status,
        discount: Number(discount) || 0,
        delivery_fee: Number(deliveryFee) || 0,
        total: computedTotal,
        notes,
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
            <h2>طلب رقم {order.order_number || order.id}</h2>
            <span style={{ fontSize: 12, color: 'var(--text-muted)' }}>
              فرع {branchName} • {formatDateTime(order.created_at)}
            </span>
          </div>
          <button type="button" className="btn btn-outline btn-sm" onClick={onClose}>
            <X size={16} />
          </button>
        </div>

        <div className="summary-box">
          {order.delivery_address && (
            <div style={{ display: 'flex', gap: 8, fontSize: 13 }}>
              <MapPin size={16} style={{ color: 'var(--gold-dark)', flexShrink: 0 }} />
              <span>{order.delivery_address}</span>
            </div>
          )}
          {order.customer_phone && (
            <div style={{ display: 'flex', gap: 8, fontSize: 13 }}>
              <Phone size={16} style={{ color: 'var(--gold-dark)', flexShrink: 0 }} />
              <span className="tabular">{order.customer_phone}</span>
            </div>
          )}
          <div style={{ display: 'flex', gap: 8, fontSize: 13 }}>
            <CreditCard size={16} style={{ color: 'var(--gold-dark)', flexShrink: 0 }} />
            <span>
              {order.payment_method === 'electronic'
                ? 'دفع إلكتروني'
                : 'نقدي عند الاستلام'}
              {' — '}
              {order.fulfillment === 'pickup' ? 'استلام من الفرع' : 'توصيل للمنزل'}
            </span>
          </div>
        </div>

        <h3 style={{ margin: '0 0 10px', fontSize: 14, color: 'var(--navy)' }}>
          المنتجات المطلوبة
        </h3>
        <div className="summary-box">
          {(order.items || []).map((item, idx) => (
            <div className="summary-line" key={`${item.product_id || idx}`}>
              <span>
                {item.product_name} × {item.quantity}
              </span>
              <strong className="tabular">{formatCurrency(item.line_total)}</strong>
            </div>
          ))}
          <div className="summary-line total">
            <span>قيمة المنتجات</span>
            <span className="tabular">{formatCurrency(subtotal)}</span>
          </div>
        </div>

        <form onSubmit={handleSave}>
          <div className="field">
            <label htmlFor="order-status">تحديث حالة الطلب</label>
            <select
              id="order-status"
              className="select"
              value={status}
              onChange={(e) => setStatus(e.target.value)}
            >
              {Object.entries(ORDER_STATUS_META).map(([key, meta]) => (
                <option key={key} value={key}>
                  {meta.label}
                </option>
              ))}
            </select>
          </div>

          <div className="form-row">
            <div className="field">
              <label htmlFor="order-discount">الخصم (ج.م)</label>
              <input
                id="order-discount"
                type="number"
                min="0"
                step="0.5"
                className="input tabular"
                value={discount}
                onChange={(e) => setDiscount(e.target.value)}
              />
            </div>

            <div className="field">
              <label htmlFor="order-fee">رسوم التوصيل (ج.م)</label>
              <input
                id="order-fee"
                type="number"
                min="0"
                step="1"
                className="input tabular"
                value={deliveryFee}
                onChange={(e) => setDeliveryFee(e.target.value)}
              />
            </div>
          </div>

          <div className="field">
            <label htmlFor="order-notes">ملاحظات للعميل أو المندوب</label>
            <textarea
              id="order-notes"
              className="textarea"
              value={notes}
              onChange={(e) => setNotes(e.target.value)}
              placeholder="مثال: تم تجهيز البديل بنفس المادة الفعالة..."
            />
          </div>

          <div className="summary-box">
            <div className="summary-line total" style={{ borderTop: 0, paddingTop: 0 }}>
              <span>الإجمالي النهائي بعد التعديل</span>
              <span className="tabular">{formatCurrency(computedTotal)}</span>
            </div>
          </div>

          <div style={{ display: 'flex', gap: 10, justifyContent: 'flex-end' }}>
            <button type="button" className="btn btn-outline" onClick={onClose}>
              إلغاء
            </button>
            <button type="submit" className="btn btn-primary" disabled={saving}>
              {saving ? 'جارٍ الحفظ...' : 'حفظ التحديث وإبلاغ العميل'}
            </button>
          </div>
        </form>
      </div>
    </div>
  );
}
