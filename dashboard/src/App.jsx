import { useCallback, useEffect, useState } from 'react';
import {
  LayoutDashboard,
  ClipboardList,
  FileImage,
  Package,
  Store,
  RefreshCw,
  LogOut,
  Menu,
  X,
} from 'lucide-react';
import { supabase, BRANCH_META } from './lib/supabase';
import {
  DEMO_BRANCHES,
  DEMO_NOTIFICATIONS,
  DEMO_ORDERS,
  DEMO_PRESCRIPTIONS,
  DEMO_PRODUCTS,
} from './data/demoData';
import AuthScreen from './components/AuthScreen';
import OverviewSection from './components/OverviewSection';
import OrdersSection from './components/OrdersSection';
import PrescriptionsSection from './components/PrescriptionsSection';
import ProductsSection from './components/ProductsSection';
import BranchesNotificationsSection from './components/BranchesNotificationsSection';

const NAV_ITEMS = [
  { id: 'overview', label: 'لوحة الملخص', icon: LayoutDashboard },
  { id: 'orders', label: 'إدارة الطلبات', icon: ClipboardList },
  { id: 'prescriptions', label: 'مراجعة الروشتات', icon: FileImage },
  { id: 'products', label: 'المنتجات والمخزون', icon: Package },
  { id: 'branches', label: 'الفروع والإشعارات', icon: Store },
];

export default function App() {
  const [mode, setMode] = useState(null); // null | 'demo' | 'live'
  const [user, setUser] = useState(null);
  const [staff, setStaff] = useState(null);
  const [page, setPage] = useState('overview');
  const [selectedBranch, setSelectedBranch] = useState('all');
  const [sidebarOpen, setSidebarOpen] = useState(false);

  const [branches, setBranches] = useState(DEMO_BRANCHES);
  const [orders, setOrders] = useState(DEMO_ORDERS);
  const [products, setProducts] = useState(DEMO_PRODUCTS);
  const [prescriptions, setPrescriptions] = useState(DEMO_PRESCRIPTIONS);
  const [notifications, setNotifications] = useState(DEMO_NOTIFICATIONS);
  const [activeOrder, setActiveOrder] = useState(null);

  const [loading, setLoading] = useState(false);
  const [toast, setToast] = useState('');

  const showToast = useCallback((msg) => {
    setToast(msg);
    setTimeout(() => {
      setToast((curr) => (curr === msg ? '' : curr));
    }, 3200);
  }, []);

  const loadLiveData = useCallback(async () => {
    setLoading(true);
    try {
      const [branchRes, prodRes, notifRes] = await Promise.allSettled([
        supabase.from('branches').select('id, name, code, address, active'),
        supabase
          .from('products')
          .select(
            'id, name, category, description, selling_price, is_active, inventory(branch_id, quantity, reserved_quantity)',
          )
          .order('name'),
        supabase
          .from('notifications')
          .select('id, title, body, created_at, read_at')
          .order('created_at', { ascending: false })
          .limit(30),
      ]);

      if (branchRes.status === 'fulfilled' && branchRes.value.data?.length) {
        setBranches(
          branchRes.value.data.map((b) => {
            const meta = BRANCH_META.find((m) => m.id === b.id);
            return { ...b, phone: meta?.whatsapp || b.phone || '' };
          }),
        );
      }

      if (prodRes.status === 'fulfilled' && prodRes.value.data) {
        setProducts(
          prodRes.value.data.map((p) => {
            const stock = {};
            for (const inv of p.inventory || []) {
              const available =
                (Number(inv.quantity) || 0) - (Number(inv.reserved_quantity) || 0);
              stock[inv.branch_id] = available;
            }
            return {
              id: p.id,
              name: p.name,
              category: p.category || 'منتجات',
              selling_price: Number(p.selling_price) || 0,
              description: p.description || '',
              is_active: p.is_active !== false,
              stock,
            };
          }),
        );
      }

      if (notifRes.status === 'fulfilled' && notifRes.value.data) {
        setNotifications(notifRes.value.data);
      }

      // Admin RPC for orders
      const ordersRes = await supabase.rpc('admin_get_orders', { p_limit: 100 });
      if (!ordersRes.error && Array.isArray(ordersRes.data)) {
        setOrders(ordersRes.data);
      } else {
        setOrders([]);
      }

      // Prescriptions with signed URLs
      const rxRes = await supabase
        .from('prescriptions')
        .select('*')
        .order('created_at', { ascending: false })
        .limit(60);
      if (!rxRes.error && Array.isArray(rxRes.data)) {
        const enriched = await Promise.all(
          rxRes.data.map(async (rx) => {
            if (!rx.image_path) return rx;
            const { data: signed } = await supabase.storage
              .from('prescriptions')
              .createSignedUrl(rx.image_path, 3600);
            return { ...rx, signed_url: signed?.signedUrl || null };
          }),
        );
        setPrescriptions(enriched);
      } else {
        setPrescriptions([]);
      }
    } catch (err) {
      showToast(`تنبيه أثناء جلب البيانات: ${err.message || err}`);
    } finally {
      setLoading(false);
    }
  }, [showToast]);

  useEffect(() => {
    supabase.auth.getSession().then(({ data }) => {
      if (data.session?.user) {
        setUser(data.session.user);
        setStaff({ full_name: data.session.user.email, role: 'admin' });
        setMode('live');
      }
    });
  }, []);

  useEffect(() => {
    if (mode === 'live') {
      loadLiveData();
    }
  }, [mode, loadLiveData]);

  function enterDemo() {
    setBranches(DEMO_BRANCHES);
    setOrders(DEMO_ORDERS);
    setProducts(DEMO_PRODUCTS);
    setPrescriptions(DEMO_PRESCRIPTIONS);
    setNotifications(DEMO_NOTIFICATIONS);
    setUser({ email: 'demo@bmp-pharmacies.com' });
    setStaff({ full_name: 'د. محمد (معاينة)', role: 'admin' });
    setMode('demo');
    showToast('تم فتح وضع المعاينة التجريبي ببيانات واقعية لفرعي خسرو وحيدر');
  }

  async function handleSignOut() {
    if (mode === 'live') {
      await supabase.auth.signOut();
    }
    setMode(null);
    setUser(null);
    setStaff(null);
    setActiveOrder(null);
  }

  async function handleUpdateOrder(orderId, patch) {
    if (mode === 'live') {
      const { error } = await supabase.rpc('admin_update_order_status', {
        p_order_id: orderId,
        p_status: patch.status,
        p_discount: patch.discount,
        p_delivery_fee: patch.delivery_fee,
        p_notes: patch.notes,
      });
      if (error) {
        showToast(`تعذر تحديث الطلب: ${error.message}`);
        return;
      }
      await loadLiveData();
      showToast('تم تحديث حالة الطلب وإرسال إشعار للعميل');
      return;
    }

    setOrders((prev) =>
      prev.map((o) => (o.id === orderId ? { ...o, ...patch } : o)),
    );
    showToast('تم تحديث الطلب بنجاح (وضع المعاينة)');
  }

  async function handleReviewRx(rxId, patch) {
    if (mode === 'live') {
      const { error } = await supabase
        .from('prescriptions')
        .update({
          ...patch,
          reviewed_by: user?.id || null,
          reviewed_at: new Date().toISOString(),
        })
        .eq('id', rxId);
      if (error) {
        showToast(`تعذر حفظ مراجعة الروشتة: ${error.message}`);
        return;
      }
      await loadLiveData();
      showToast('تم حفظ مراجعة الصيدلي');
      return;
    }

    setPrescriptions((prev) =>
      prev.map((r) => (r.id === rxId ? { ...r, ...patch } : r)),
    );
    showToast('تم حفظ مراجعة الروشتة (وضع المعاينة)');
  }

  async function handleSaveProduct(item) {
    if (mode === 'live') {
      if (item.id) {
        const { error } = await supabase
          .from('products')
          .update({
            name: item.name,
            category: item.category,
            selling_price: item.selling_price,
            description: item.description,
            is_active: item.is_active,
          })
          .eq('id', item.id);
        if (error) {
          showToast(`تعذر تعديل المنتج: ${error.message}`);
          return;
        }
        for (const [branchId, qty] of Object.entries(item.stock)) {
          await supabase.from('inventory').upsert(
            {
              product_id: item.id,
              branch_id: branchId,
              quantity: qty,
            },
            { onConflict: 'product_id,branch_id' },
          );
        }
      } else {
        const { data: created, error } = await supabase
          .from('products')
          .insert({
            name: item.name,
            category: item.category,
            selling_price: item.selling_price,
            description: item.description,
            is_active: item.is_active,
          })
          .select()
          .single();
        if (error) {
          showToast(`تعذر إضافة المنتج: ${error.message}`);
          return;
        }
        for (const [branchId, qty] of Object.entries(item.stock)) {
          await supabase.from('inventory').upsert(
            {
              product_id: created.id,
              branch_id: branchId,
              quantity: qty,
            },
            { onConflict: 'product_id,branch_id' },
          );
        }
      }
      await loadLiveData();
      showToast('تم حفظ المنتج والمخزون في Supabase');
      return;
    }

    if (item.id) {
      setProducts((prev) => prev.map((p) => (p.id === item.id ? item : p)));
      showToast('تم تحديث المنتج والمخزون (وضع المعاينة)');
    } else {
      setProducts((prev) => [
        { ...item, id: `p-${Date.now()}` },
        ...prev,
      ]);
      showToast('تمت إضافة المنتج الجديد (وضع المعاينة)');
    }
  }

  async function handleSendNotification({ title, body }) {
    if (mode === 'live') {
      const { error } = await supabase
        .from('notifications')
        .insert({ title, body });
      if (error) {
        showToast(`تعذر إرسال الإشعار: ${error.message}`);
        return;
      }
      await loadLiveData();
      showToast('تم إرسال الإشعار بنجاح إلى التطبيق');
      return;
    }

    setNotifications((prev) => [
      {
        id: `n-${Date.now()}`,
        title,
        body,
        created_at: new Date().toISOString(),
        read_at: null,
      },
      ...prev,
    ]);
    showToast('تم تسجيل الإشعار (وضع المعاينة)');
  }

  if (!mode) {
    return (
      <AuthScreen
        onDemoEnter={enterDemo}
        onLiveSuccess={(authUser, staffRow) => {
          setUser(authUser);
          setStaff(staffRow);
          setMode('live');
          if (staffRow?.warning) showToast(staffRow.warning);
        }}
      />
    );
  }

  const pendingOrdersCount = orders.filter((o) => o.status === 'pending').length;
  const pendingRxCount = prescriptions.filter((r) => r.status === 'pending').length;
  const activeNav = NAV_ITEMS.find((n) => n.id === page) || NAV_ITEMS[0];

  return (
    <div className="app-shell">
      <div
        className={`sidebar-overlay ${sidebarOpen ? 'open' : ''}`}
        onClick={() => setSidebarOpen(false)}
      />

      <aside className={`sidebar ${sidebarOpen ? 'open' : ''}`}>
        <div className="sidebar-brand">
          <div className="brand-mark">BMP</div>
          <div>
            <strong>BMP PHARMACIES</strong>
            <span>لوحة التحكم الإدارية</span>
          </div>
          <button
            type="button"
            className="mobile-menu-btn"
            style={{ marginInlineStart: 'auto', background: 'transparent', color: '#fff', borderColor: 'rgba(255,255,255,0.2)' }}
            onClick={() => setSidebarOpen(false)}
          >
            <X size={16} />
          </button>
        </div>

        <nav className="sidebar-nav">
          {NAV_ITEMS.map((item) => {
            const Icon = item.icon;
            const badge =
              item.id === 'orders'
                ? pendingOrdersCount
                : item.id === 'prescriptions'
                  ? pendingRxCount
                  : 0;
            return (
              <button
                key={item.id}
                type="button"
                className={`nav-item ${page === item.id ? 'active' : ''}`}
                onClick={() => {
                  setPage(item.id);
                  setSidebarOpen(false);
                }}
              >
                <Icon size={18} />
                <span>{item.label}</span>
                {badge > 0 && <span className="nav-badge tabular">{badge}</span>}
              </button>
            );
          })}
        </nav>

        <div className="sidebar-footer">
          <div className="user-chip">
            <div className="user-avatar">
              {(staff?.full_name || user?.email || 'B').slice(0, 1).toUpperCase()}
            </div>
            <div className="user-chip-info">
              <strong>{staff?.full_name || user?.email || 'مدير BMP'}</strong>
              <span>{mode === 'demo' ? 'وضع المعاينة التجريبي' : staff?.role || 'admin'}</span>
            </div>
          </div>

          <button
            type="button"
            className="btn btn-outline btn-sm btn-block"
            style={{
              background: 'rgba(255,255,255,0.06)',
              color: '#fff',
              borderColor: 'rgba(255,255,255,0.14)',
            }}
            onClick={handleSignOut}
          >
            <LogOut size={14} />
            تسجيل الخروج
          </button>
        </div>
      </aside>

      <div className="main-area">
        <header className="topbar">
          <div className="topbar-title-group">
            <button
              type="button"
              className="mobile-menu-btn"
              onClick={() => setSidebarOpen(true)}
              aria-label="فتح القائمة"
            >
              <Menu size={18} />
            </button>
            <h1>{activeNav.label}</h1>
          </div>

          <div className="topbar-actions">
            <div className="branch-segmented" role="tablist" aria-label="تصفية حسب الفرع">
              <button
                type="button"
                className={selectedBranch === 'all' ? 'active' : ''}
                onClick={() => setSelectedBranch('all')}
              >
                كل الفروع
              </button>
              {branches.map((b) => (
                <button
                  key={b.id}
                  type="button"
                  className={selectedBranch === b.id ? 'active' : ''}
                  onClick={() => setSelectedBranch(b.id)}
                >
                  {b.name}
                </button>
              ))}
            </div>

            <span className={`mode-pill ${mode}`}>
              {mode === 'live' ? 'متصل بـ Supabase' : 'وضع المعاينة'}
            </span>

            {mode === 'live' && (
              <button
                type="button"
                className="btn btn-outline btn-sm"
                onClick={loadLiveData}
                disabled={loading}
              >
                <RefreshCw size={14} />
                تحديث
              </button>
            )}
          </div>
        </header>

        <main className="content">
          {page === 'overview' && (
            <OverviewSection
              orders={orders}
              products={products}
              prescriptions={prescriptions}
              branches={branches}
              selectedBranch={selectedBranch}
              onNavigate={setPage}
              onSelectOrder={(order) => {
                setActiveOrder(order);
                setPage('orders');
              }}
            />
          )}

          {page === 'orders' && (
            <OrdersSection
              orders={orders}
              branches={branches}
              selectedBranch={selectedBranch}
              activeOrder={activeOrder}
              onSelectOrder={setActiveOrder}
              onUpdateOrder={handleUpdateOrder}
            />
          )}

          {page === 'prescriptions' && (
            <PrescriptionsSection
              prescriptions={prescriptions}
              branches={branches}
              selectedBranch={selectedBranch}
              onReview={handleReviewRx}
            />
          )}

          {page === 'products' && (
            <ProductsSection
              products={products}
              branches={branches}
              selectedBranch={selectedBranch}
              onSaveProduct={handleSaveProduct}
            />
          )}

          {page === 'branches' && (
            <BranchesNotificationsSection
              branches={branches}
              notifications={notifications}
              onSendNotification={handleSendNotification}
            />
          )}
        </main>
      </div>

      {toast && <div className="toast">{toast}</div>}
    </div>
  );
}
