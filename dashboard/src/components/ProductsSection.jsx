import { useMemo, useState } from 'react';
import { Search, Plus, Pencil, X } from 'lucide-react';
import { formatCurrency } from '../lib/supabase';

export default function ProductsSection({
  products,
  branches,
  selectedBranch,
  onSaveProduct,
}) {
  const [search, setSearch] = useState('');
  const [categoryFilter, setCategoryFilter] = useState('الكل');
  const [onlyLowStock, setOnlyLowStock] = useState(false);
  const [editing, setEditing] = useState(null);

  const categories = useMemo(() => {
    const set = new Set(['الكل', 'أدوية', 'فيتامينات', 'العناية بالبشرة', 'منتجات']);
    products.forEach((p) => {
      if (p.category) set.add(p.category);
    });
    return Array.from(set);
  }, [products]);

  const filtered = useMemo(() => {
    const q = search.trim().toLowerCase();
    return products.filter((p) => {
      if (categoryFilter !== 'الكل' && p.category !== categoryFilter) return false;
      if (q && !`${p.name} ${p.category} ${p.description || ''}`.toLowerCase().includes(q)) {
        return false;
      }
      if (onlyLowStock) {
        const stockMap = p.stock || {};
        const low =
          selectedBranch === 'all'
            ? branches.some((b) => Number(stockMap[b.id] ?? 0) <= 5)
            : Number(stockMap[selectedBranch] ?? 0) <= 5;
        if (!low) return false;
      }
      return true;
    });
  }, [products, categoryFilter, search, onlyLowStock, selectedBranch, branches]);

  const stockBadge = (qty) => {
    const n = Number(qty) || 0;
    if (n <= 0) return <span className="badge danger tabular">نفد (0)</span>;
    if (n <= 5) return <span className="badge warning tabular">منخفض ({n})</span>;
    return <span className="badge success tabular">{n}</span>;
  };

  return (
    <>
      <section className="card">
        <div className="toolbar" style={{ marginBottom: 14 }}>
          <div className="search-box">
            <Search size={16} />
            <input
              type="text"
              className="input"
              placeholder="ابحث عن منتج أو قسم..."
              value={search}
              onChange={(e) => setSearch(e.target.value)}
            />
          </div>

          <div style={{ display: 'flex', gap: 8, flexWrap: 'wrap' }}>
            <button
              type="button"
              className={`pill-btn ${onlyLowStock ? 'active' : ''}`}
              onClick={() => setOnlyLowStock((v) => !v)}
            >
              النواقص فقط (≤ 5)
            </button>
            <button
              type="button"
              className="btn btn-primary btn-sm"
              onClick={() =>
                setEditing({
                  id: null,
                  name: '',
                  category: 'أدوية',
                  selling_price: '',
                  description: '',
                  is_active: true,
                  stock: Object.fromEntries(branches.map((b) => [b.id, 0])),
                })
              }
            >
              <Plus size={15} />
              إضافة منتج
            </button>
          </div>
        </div>

        <div className="filter-pills" style={{ marginBottom: 14 }}>
          {categories.map((cat) => (
            <button
              key={cat}
              type="button"
              className={`pill-btn ${categoryFilter === cat ? 'active' : ''}`}
              onClick={() => setCategoryFilter(cat)}
            >
              {cat}
            </button>
          ))}
        </div>

        <div className="table-wrap">
          <table>
            <thead>
              <tr>
                <th>المنتج</th>
                <th>القسم</th>
                <th>السعر</th>
                {branches.map((b) => (
                  <th key={b.id}>مخزون {b.name}</th>
                ))}
                <th>الحالة</th>
                <th>تعديل</th>
              </tr>
            </thead>
            <tbody>
              {filtered.map((p) => (
                <tr key={p.id}>
                  <td>
                    <strong style={{ color: 'var(--navy)' }}>{p.name}</strong>
                    {p.description && (
                      <div style={{ fontSize: 11, color: 'var(--text-muted)', maxWidth: 260 }}>
                        {p.description}
                      </div>
                    )}
                  </td>
                  <td>{p.category}</td>
                  <td className="tabular">
                    <strong>{formatCurrency(p.selling_price)}</strong>
                  </td>
                  {branches.map((b) => (
                    <td key={b.id}>{stockBadge(p.stock?.[b.id] ?? 0)}</td>
                  ))}
                  <td>
                    {p.is_active !== false ? (
                      <span className="badge success">نشط</span>
                    ) : (
                      <span className="badge neutral">متوقف</span>
                    )}
                  </td>
                  <td>
                    <button
                      type="button"
                      className="btn btn-outline btn-sm"
                      onClick={() => setEditing(p)}
                    >
                      <Pencil size={13} />
                      تعديل
                    </button>
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
          {filtered.length === 0 && (
            <div className="empty-state">لا توجد منتجات مطابقة لخيارات البحث.</div>
          )}
        </div>
      </section>

      {editing && (
        <ProductModal
          product={editing}
          branches={branches}
          onClose={() => setEditing(null)}
          onSave={onSaveProduct}
        />
      )}
    </>
  );
}

function ProductModal({ product, branches, onClose, onSave }) {
  const [name, setName] = useState(product.name || '');
  const [category, setCategory] = useState(product.category || 'أدوية');
  const [price, setPrice] = useState(String(product.selling_price ?? ''));
  const [description, setDescription] = useState(product.description || '');
  const [isActive, setIsActive] = useState(product.is_active !== false);
  const [stock, setStock] = useState(
    Object.fromEntries(branches.map((b) => [b.id, String(product.stock?.[b.id] ?? 0)])),
  );
  const [saving, setSaving] = useState(false);

  async function handleSubmit(e) {
    e.preventDefault();
    if (!name.trim() || price === '') return;
    setSaving(true);
    try {
      await onSave({
        id: product.id,
        name: name.trim(),
        category: category.trim() || 'منتجات',
        selling_price: Number(price) || 0,
        description: description.trim(),
        is_active: isActive,
        stock: Object.fromEntries(
          branches.map((b) => [b.id, Math.max(0, Number(stock[b.id]) || 0)]),
        ),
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
          <h2>{product.id ? 'تعديل منتج ومخزون' : 'إضافة منتج جديد'}</h2>
          <button type="button" className="btn btn-outline btn-sm" onClick={onClose}>
            <X size={16} />
          </button>
        </div>

        <form onSubmit={handleSubmit}>
          <div className="field">
            <label htmlFor="prod-name">اسم المنتج</label>
            <input
              id="prod-name"
              type="text"
              className="input"
              required
              value={name}
              onChange={(e) => setName(e.target.value)}
              placeholder="مثال: Panadol Extra"
            />
          </div>

          <div className="form-row">
            <div className="field">
              <label htmlFor="prod-cat">القسم</label>
              <select
                id="prod-cat"
                className="select"
                value={category}
                onChange={(e) => setCategory(e.target.value)}
              >
                <option value="أدوية">أدوية</option>
                <option value="فيتامينات">فيتامينات</option>
                <option value="العناية بالبشرة">العناية بالبشرة</option>
                <option value="منتجات">منتجات</option>
              </select>
            </div>
            <div className="field">
              <label htmlFor="prod-price">سعر البيع (ج.م)</label>
              <input
                id="prod-price"
                type="number"
                min="0"
                step="0.5"
                required
                className="input tabular"
                value={price}
                onChange={(e) => setPrice(e.target.value)}
              />
            </div>
          </div>

          <div className="field">
            <label htmlFor="prod-desc">الوصف</label>
            <textarea
              id="prod-desc"
              className="textarea"
              value={description}
              onChange={(e) => setDescription(e.target.value)}
              placeholder="نبذة مختصرة عن المنتج أو طريقة الاستخدام..."
            />
          </div>

          <div className="form-row">
            {branches.map((b) => (
              <div className="field" key={b.id}>
                <label htmlFor={`stock-${b.id}`}>كمية فرع {b.name}</label>
                <input
                  id={`stock-${b.id}`}
                  type="number"
                  min="0"
                  className="input tabular"
                  value={stock[b.id] ?? '0'}
                  onChange={(e) =>
                    setStock((prev) => ({ ...prev, [b.id]: e.target.value }))
                  }
                />
              </div>
            ))}
          </div>

          <div className="field" style={{ flexDirection: 'row', alignItems: 'center', gap: 8 }}>
            <input
              id="prod-active"
              type="checkbox"
              checked={isActive}
              onChange={(e) => setIsActive(e.target.checked)}
            />
            <label htmlFor="prod-active" style={{ margin: 0 }}>
              متاح للعرض داخل تطبيق العملاء
            </label>
          </div>

          <div style={{ display: 'flex', gap: 10, justifyContent: 'flex-end', marginTop: 14 }}>
            <button type="button" className="btn btn-outline" onClick={onClose}>
              إلغاء
            </button>
            <button type="submit" className="btn btn-primary" disabled={saving}>
              {saving ? 'جارٍ الحفظ...' : 'حفظ التغييرات'}
            </button>
          </div>
        </form>
      </div>
    </div>
  );
}
