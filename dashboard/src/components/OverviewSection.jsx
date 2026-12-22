import {
  ShoppingBag,
  Banknote,
  FileImage,
  AlertTriangle,
  ArrowUpLeft,
} from 'lucide-react';
import {
  ORDER_STATUS_META,
  formatCurrency,
  formatDateTime,
} from '../lib/supabase';
import { WEEKLY_SALES_SERIES } from '../data/demoData';

export default function OverviewSection({
  orders,
  products,
  prescriptions,
  branches,
  selectedBranch,
  onNavigate,
  onSelectOrder,
}) {
  const filteredOrders =
    selectedBranch === 'all'
      ? orders
      : orders.filter((o) => o.branch_id === selectedBranch);

  const filteredRx =
    selectedBranch === 'all'
      ? prescriptions
      : prescriptions.filter((r) => r.branch_id === selectedBranch);

  const pendingOrders = filteredOrders.filter((o) => o.status === 'pending').length;
  const pendingRx = filteredRx.filter((r) => r.status === 'pending').length;
  const totalRevenue = filteredOrders
    .filter((o) => o.status !== 'cancelled')
    .reduce((sum, o) => sum + (Number(o.total) || 0), 0);

  const lowStockCount = products.reduce((count, p) => {
    const stockMap = p.stock || {};
    const qty =
      selectedBranch === 'all'
        ? Object.values(stockMap).some((v) => Number(v) <= 5)
        : Number(stockMap[selectedBranch] ?? 0) <= 5;
    return count + (qty ? 1 : 0);
  }, 0);

  const maxSale = Math.max(
    ...WEEKLY_SALES_SERIES.map((d) => Math.max(d.khosro, d.haidar)),
    1,
  );

  const branchStats = branches.map((b) => {
    const bOrders = orders.filter(
      (o) => o.branch_id === b.id && o.status !== 'cancelled',
    );
    const revenue = bOrders.reduce((s, o) => s + (Number(o.total) || 0), 0);
    return {
      ...b,
      ordersCount: bOrders.length,
      revenue,
    };
  });

  const totalBranchRev =
    branchStats.reduce((s, b) => s + b.revenue, 0) || 1;

  const getBranchName = (id) =>
    branches.find((b) => b.id === id)?.name || 'فرع BMP';

  return (
    <>
      <section className="kpi-grid">
        <div className="kpi-card">
          <div className="kpi-top">
            <span className="kpi-label">إجمالي الطلبات</span>
            <div className="kpi-icon">
              <ShoppingBag size={19} />
            </div>
          </div>
          <div className="kpi-value tabular">{filteredOrders.length}</div>
          <div className="kpi-foot">{pendingOrders} طلب قيد المراجعة الآن</div>
        </div>

        <div className="kpi-card">
          <div className="kpi-top">
            <span className="kpi-label">إجمالي المبيعات</span>
            <div className="kpi-icon">
              <Banknote size={19} />
            </div>
          </div>
          <div className="kpi-value tabular">{formatCurrency(totalRevenue)}</div>
          <div className="kpi-foot">يشمل الطلبات النشطة والمكتملة</div>
        </div>

        <div className="kpi-card">
          <div className="kpi-top">
            <span className="kpi-label">روشتات بانتظار الصيدلي</span>
            <div className="kpi-icon">
              <FileImage size={19} />
            </div>
          </div>
          <div className="kpi-value tabular">{pendingRx}</div>
          <div className="kpi-foot">من أصل {filteredRx.length} روشتة مسجلة</div>
        </div>

        <div className="kpi-card">
          <div className="kpi-top">
            <span className="kpi-label">تنبيهات نقص المخزون</span>
            <div className="kpi-icon">
              <AlertTriangle size={19} />
            </div>
          </div>
          <div className="kpi-value tabular">{lowStockCount}</div>
          <div className="kpi-foot">أصناف برصيد 5 عبوات أو أقل</div>
        </div>
      </section>

      <section className="overview-grid">
        <div className="card">
          <div className="card-header">
            <div>
              <h2>مبيعات الأسبوع حسب الفرع</h2>
              <p>مقارنة الأداء اليومي بين خسرو وحيدر</p>
            </div>
            <div className="chart-legend">
              <span>
                <i className="legend-dot" style={{ background: 'var(--navy)' }} />
                خسرو
              </span>
              <span>
                <i className="legend-dot" style={{ background: 'var(--gold)' }} />
                حيدر
              </span>
            </div>
          </div>

          <div className="bar-chart">
            {WEEKLY_SALES_SERIES.map((d) => (
              <div className="bar-col" key={d.day}>
                <div className="bar-pair">
                  <div
                    className="bar khosro"
                    title={`خسرو: ${formatCurrency(d.khosro)}`}
                    style={{ height: `${Math.round((d.khosro / maxSale) * 100)}%` }}
                  />
                  <div
                    className="bar haidar"
                    title={`حيدر: ${formatCurrency(d.haidar)}`}
                    style={{ height: `${Math.round((d.haidar / maxSale) * 100)}%` }}
                  />
                </div>
                <span className="bar-label">{d.day}</span>
              </div>
            ))}
          </div>
        </div>

        <div className="card">
          <div className="card-header">
            <div>
              <h2>توزيع الطلبات بين الفروع</h2>
              <p>نسبة الإيرادات المسجلة حاليًا</p>
            </div>
          </div>

          <div className="branch-compare">
            {branchStats.map((b, idx) => {
              const pct = Math.round((b.revenue / totalBranchRev) * 100);
              return (
                <div className="branch-meter" key={b.id}>
                  <div className="branch-meter-top">
                    <span>فرع {b.name}</span>
                    <span className="tabular">{formatCurrency(b.revenue)}</span>
                  </div>
                  <div className="progress-track">
                    <div
                      className={`progress-fill ${idx === 1 ? 'gold' : ''}`}
                      style={{ width: `${pct}%` }}
                    />
                  </div>
                  <div className="branch-meter-sub">
                    <span>{b.ordersCount} طلب</span>
                    <span className="tabular">{pct}% من الإجمالي</span>
                  </div>
                </div>
              );
            })}
          </div>
        </div>
      </section>

      <section className="card">
        <div className="card-header">
          <div>
            <h2>أحدث الطلبات الواردة</h2>
            <p>اضغط على أي طلب لعرض التفاصيل وتحديث الحالة</p>
          </div>
          <button
            type="button"
            className="btn btn-outline btn-sm"
            onClick={() => onNavigate('orders')}
          >
            عرض كل الطلبات
            <ArrowUpLeft size={14} />
          </button>
        </div>

        <div className="table-wrap">
          <table>
            <thead>
              <tr>
                <th>رقم الطلب</th>
                <th>الفرع</th>
                <th>الاستلام</th>
                <th>الإجمالي</th>
                <th>الحالة</th>
                <th>الوقت</th>
              </tr>
            </thead>
            <tbody>
              {filteredOrders.slice(0, 5).map((order) => {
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
                    <td>{getBranchName(order.branch_id)}</td>
                    <td>
                      {order.fulfillment === 'pickup' ? 'استلام من الفرع' : 'توصيل للمنزل'}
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
          {filteredOrders.length === 0 && (
            <div className="empty-state">لا توجد طلبات مسجلة لهذا الفرع بعد.</div>
          )}
        </div>
      </section>
    </>
  );
}
