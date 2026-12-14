import { useMemo, useRef, useState } from "react";
import { api, availability, Availability, Category, imageSrc, isSoldOut, MenuItem, soldOutUntilFor, uploadImage } from "../api";
import { money } from "../format";
import { useLang, useT } from "../i18n";
import { Chip, Empty, ErrorBox, Field, Icon, Loading, Modal, SearchBox, Seg, Spinner, Toggle, useAsync, useConfirm, useToast } from "../ui";

export default function Menu() {
  const t = useT();
  const { lang } = useLang();
  const toast = useToast();
  const confirm = useConfirm();
  const [cat, setCat] = useState<number | "all">("all");
  const [search, setSearch] = useState("");
  const [show, setShow] = useState<"all" | "active" | "hidden" | "soldout">("all");
  const [editItem, setEditItem] = useState<Partial<MenuItem> | null>(null);
  const [editCat, setEditCat] = useState<Partial<Category> | null>(null);

  const cats = useAsync(() => api.get<{ data: Category[] }>("/admin/menu/categories").then((r) => r.data), []);
  const items = useAsync(() => api.get<{ data: MenuItem[] }>("/admin/menu/items").then((r) => r.data), []);

  const visible = useMemo(() => {
    const s = search.trim().toLowerCase();
    return (items.data ?? []).filter(
      (i) =>
        (cat === "all" || i.categoryId === cat) &&
        (show === "all" || (show === "soldout" ? isSoldOut(i) : show === "active" ? i.isActive : !i.isActive)) &&
        (!s || i.title.toLowerCase().includes(s) || (i.description ?? "").toLowerCase().includes(s))
    );
  }, [items.data, cat, search, show]);

  // Drag & drop of items is only meaningful inside one category, unfiltered.
  const canReorder = typeof cat === "number" && show === "all" && !search.trim();
  const dragItem = useRef<number | null>(null);
  const [overItem, setOverItem] = useState<number | null>(null);
  const dropItem = async (targetId: number) => {
    setOverItem(null);
    const fromId = dragItem.current;
    dragItem.current = null;
    if (!items.data || fromId === null || fromId === targetId || typeof cat !== "number") return;
    const inCat = visible.map((i) => i.id);
    const a = inCat.indexOf(fromId);
    const b = inCat.indexOf(targetId);
    if (a < 0 || b < 0) return;
    inCat.splice(b, 0, inCat.splice(a, 1)[0]);
    const prev = items.data;
    const pos = new Map(inCat.map((id, i) => [id, i]));
    // Same order on screen right away: the category's items, in the new order.
    const others = prev.filter((x) => x.categoryId !== cat);
    const mine = inCat.map((id) => prev.find((x) => x.id === id)!).map((x) => ({ ...x, position: pos.get(x.id)! }));
    items.setData([...mine, ...others]);
    try {
      await api.put("/admin/menu/items/reorder", { ids: inCat });
      toast.ok(t("menu.reordered"));
    } catch (e) {
      items.setData(prev);
      toast.err(e);
    }
  };

  // Several prices at once.
  const [picking, setPicking] = useState(false);
  const [picked, setPicked] = useState<Set<number>>(new Set());
  const [bulkMode, setBulkMode] = useState<"set" | "percent" | "add">("percent");
  const [bulkValue, setBulkValue] = useState("");
  const [bulkBusy, setBulkBusy] = useState(false);
  const togglePick = (id: number) =>
    setPicked((p) => {
      const n = new Set(p);
      if (n.has(id)) n.delete(id);
      else n.add(id);
      return n;
    });
  const stopPicking = () => {
    setPicking(false);
    setPicked(new Set());
    setBulkValue("");
  };
  const applyBulk = async () => {
    const value = Number(bulkValue);
    if (!picked.size || !bulkValue.trim() || !Number.isFinite(value)) return;
    const ok = await confirm({
      title: t("menu.bulkConfirm", { n: picked.size }),
      text: t(`menu.bulk.${bulkMode}Hint`, { v: value }),
      ok: t("menu.bulkApply"),
    });
    if (!ok) return;
    setBulkBusy(true);
    try {
      const r = await api.post<{ data: MenuItem[] }>("/admin/menu/items/bulk-price", { ids: [...picked], mode: bulkMode, value });
      const byId = new Map(r.data.map((x) => [x.id, x]));
      items.setData((xs) => xs && xs.map((x) => byId.get(x.id) ?? x));
      toast.ok(t("menu.bulkDone", { n: r.data.length }));
      stopPicking();
    } catch (e) {
      toast.err(e);
    } finally {
      setBulkBusy(false);
    }
  };

  const catName = (id: number) => cats.data?.find((c) => c.id === id)?.title ?? "—";

  const quick = async (it: MenuItem, patch: Partial<MenuItem>) => {
    items.setData((xs) => xs && xs.map((x) => (x.id === it.id ? { ...x, ...patch } : x)));
    try {
      await api.patch(`/admin/menu/items/${it.id}`, patch);
      toast.ok(t("savedLive"));
      cats.reload(true);
    } catch (e) {
      items.setData((xs) => xs && xs.map((x) => (x.id === it.id ? it : x)));
      toast.err(e);
    }
  };

  const removeItem = async (it: MenuItem) => {
    if (!(await confirm({ title: t("menu.deleteItem", { name: it.title }), text: t("menu.deleteItemHint"), ok: t("delete"), danger: true }))) return;
    try {
      await api.del(`/admin/menu/items/${it.id}`);
      items.setData((xs) => xs && xs.filter((x) => x.id !== it.id));
      cats.reload(true);
      toast.ok(t("deleted"));
    } catch (e) {
      toast.err(e);
    }
  };

  const removeCat = async (c: Category) => {
    if (!(await confirm({ title: t("menu.deleteCat", { name: c.title }), ok: t("delete"), danger: true }))) return;
    try {
      await api.del(`/admin/menu/categories/${c.id}`);
      if (cat === c.id) setCat("all");
      cats.reload(true);
      toast.ok(t("deleted"));
    } catch (e) {
      toast.err(e);
    }
  };

  // Drag & drop reorder of categories → same order in the app.
  const dragId = useRef<number | null>(null);
  const [over, setOver] = useState<number | null>(null);
  const drop = async (targetId: number) => {
    setOver(null);
    const from = dragId.current;
    dragId.current = null;
    if (!cats.data || from === null || from === targetId) return;
    const list = [...cats.data];
    const a = list.findIndex((c) => c.id === from);
    const b = list.findIndex((c) => c.id === targetId);
    const [moved] = list.splice(a, 1);
    list.splice(b, 0, moved);
    const prev = cats.data;
    cats.setData(list.map((c, i) => ({ ...c, position: i })));
    try {
      await api.put("/admin/menu/categories/reorder", { ids: list.map((c) => c.id) });
      toast.ok(t("menu.reordered"));
    } catch (e) {
      cats.setData(prev);
      toast.err(e);
    }
  };

  return (
    <div className="page">
      <div className="page-head">
        <div>
          <h1>{t("nav.menu")}</h1>
          <div className="sub">{t("menu.sub")}</div>
        </div>
        <div className="grow" />
        <button className={`btn ${picking ? "primary" : ""}`} onClick={() => (picking ? stopPicking() : setPicking(true))}>
          <Icon name="money" size={16} />{t(picking ? "menu.bulkDoneBtn" : "menu.bulkPrices")}
        </button>
        <button className="btn" onClick={() => setEditCat({})}><Icon name="plus" size={16} />{t("menu.addCat")}</button>
        <button className="btn primary" disabled={!cats.data?.length} onClick={() => setEditItem({ categoryId: typeof cat === "number" ? cat : cats.data?.[0]?.id, isActive: true, isPopular: false })}>
          <Icon name="plus" size={16} />{t("menu.addItem")}
        </button>
      </div>

      {cats.error || items.error ? <ErrorBox error={cats.error || items.error} onRetry={() => { cats.reload(); items.reload(); }} /> : null}

      <div className="grid menu-layout">
        <div className="card card-pad menu-cats">
          <h3>{t("categories")}</h3>
          <div className="cats">
            <div className={`cat ${cat === "all" ? "on" : ""}`} onClick={() => setCat("all")}>
              <span>{t("all")}</span>
              <span className="count">{items.data?.length ?? ""}</span>
            </div>
            {cats.loading && !cats.data ? <Loading /> : cats.data?.map((c) => (
              <div
                key={c.id}
                className={`cat ${cat === c.id ? "on" : ""} ${over === c.id ? "drag-over" : ""}`}
                onClick={() => setCat(c.id)}
                draggable
                onDragStart={() => (dragId.current = c.id)}
                onDragOver={(e) => { e.preventDefault(); setOver(c.id); }}
                onDragLeave={() => setOver(null)}
                onDrop={() => drop(c.id)}
              >
                <span className="handle" title={t("menu.drag")}><Icon name="grip" size={14} /></span>
                <span className="ellipsis">{c.title}</span>
                <span className="count">{c.activeCount}/{c.itemCount}</span>
                <span className="acts" style={{ marginInlineStart: "auto" }}>
                  <button className="btn ghost icon sm" onClick={(e) => { e.stopPropagation(); setEditCat(c); }} aria-label={t("edit")}><Icon name="edit" size={14} /></button>
                  <button className="btn ghost icon sm danger" onClick={(e) => { e.stopPropagation(); removeCat(c); }} aria-label={t("delete")}><Icon name="trash" size={14} /></button>
                </span>
              </div>
            ))}
          </div>
        </div>

        <div>
          <div className="row" style={{ marginBottom: 14 }}>
            <SearchBox value={search} onChange={setSearch} placeholder={t("menu.search")} />
            <Seg value={show} onChange={setShow} options={[{ value: "all", label: t("all") }, { value: "active", label: t("menu.shown") }, { value: "hidden", label: t("menu.hidden") }, { value: "soldout", label: t("menu.soldOut") }]} />
          </div>
          {picking ? (
            <p className="note"><Icon name="info" size={14} />{t("menu.bulkHint")}</p>
          ) : canReorder && visible.length > 1 ? (
            <p className="note"><Icon name="grip" size={14} />{t("menu.dragItems")}</p>
          ) : null}

          {items.loading && !items.data ? (
            <div className="items">{Array.from({ length: 8 }, (_, i) => <div key={i} className="skeleton" style={{ height: 280 }} />)}</div>
          ) : visible.length ? (
            <div className="items">
              {visible.map((it, i) => {
                const src = imageSrc(it.imageUrl);
                const avail = availability(it);
                const soldOut = avail !== "yes";
                return (
                  <div
                    key={it.id}
                    className={`card item-card ${it.isActive && !soldOut ? "" : "off"} ${overItem === it.id ? "drag-over" : ""} ${picked.has(it.id) ? "picked" : ""}`}
                    style={{ animationDelay: `${Math.min(i, 12) * 30}ms` }}
                    draggable={canReorder && !picking}
                    onDragStart={() => (dragItem.current = it.id)}
                    onDragOver={(e) => { if (dragItem.current !== null) { e.preventDefault(); setOverItem(it.id); } }}
                    onDragLeave={() => setOverItem((o) => (o === it.id ? null : o))}
                    onDrop={() => dropItem(it.id)}
                  >
                    <div className="img" onClick={() => (picking ? togglePick(it.id) : setEditItem(it))}>
                      {picking && <span className="pick"><Icon name="check" size={16} /></span>}
                      {src ? <img src={src} alt="" loading="lazy" /> : <div className="center" style={{ height: "100%", padding: 0 }}><Icon name="image" size={32} /></div>}
                      <div className="tags">
                        {it.isPopular && <Chip color="var(--accent)"><Icon name="star" size={12} />{t("menu.popular")}</Chip>}
                        {!it.isActive && <Chip color="var(--error)">{t("menu.hiddenOne")}</Chip>}
                        {soldOut && <Chip color="var(--warning)"><Icon name="soldout" size={12} />{t(avail === "today" ? "menu.availToday" : "menu.availOff")}</Chip>}
                      </div>
                    </div>
                    <div className="body">
                      <div className="title">{it.title}</div>
                      <div className="muted small">{catName(it.categoryId)}</div>
                      <div className="price num">{money(it.basePrice, lang)}</div>
                    </div>
                    <div className="avail" title={t("menu.availHint")}>
                      <Seg<Availability>
                        value={avail}
                        onChange={(v) => v !== avail && quick(it, { soldOutUntil: soldOutUntilFor(v) })}
                        options={[
                          { value: "yes", label: t("menu.availYes") },
                          { value: "today", label: t("menu.availToday") },
                          { value: "off", label: t("menu.availOff") },
                        ]}
                      />
                    </div>
                    <div className="foot">
                      <Toggle checked={it.isActive} onChange={(v) => quick(it, { isActive: v })} label={<span className="small">{t("menu.inApp")}</span>} />
                      <div style={{ flex: 1 }} />
                      <button className={`btn ghost icon sm`} style={it.isPopular ? { color: "var(--accent)" } : undefined} title={t("menu.popular")} onClick={() => quick(it, { isPopular: !it.isPopular })}><Icon name="star" size={15} /></button>
                      <button className="btn ghost icon sm" onClick={() => setEditItem(it)} aria-label={t("edit")}><Icon name="edit" size={15} /></button>
                      <button className="btn ghost icon sm danger" onClick={() => removeItem(it)} aria-label={t("delete")}><Icon name="trash" size={15} /></button>
                    </div>
                  </div>
                );
              })}
            </div>
          ) : (
            <div className="card"><Empty icon="menu" text={t("menu.empty")} /></div>
          )}

          {picking && (
            <div className="bulk-bar">
              <span className="strong">{t("menu.bulkSelected", { n: picked.size })}</span>
              <button className="btn sm ghost" onClick={() => setPicked(new Set(visible.map((x) => x.id)))}>{t("menu.bulkAll")}</button>
              <div className="grow" />
              <select className="select" value={bulkMode} onChange={(e) => setBulkMode(e.target.value as any)}>
                <option value="percent">{t("menu.bulk.percent")}</option>
                <option value="add">{t("menu.bulk.add")}</option>
                <option value="set">{t("menu.bulk.set")}</option>
              </select>
              <input className="input" type="number" style={{ width: 110 }} value={bulkValue} placeholder={bulkMode === "percent" ? "+10 / -10" : "₽"} onChange={(e) => setBulkValue(e.target.value)} />
              <button className="btn primary" disabled={!picked.size || !bulkValue.trim() || bulkBusy} onClick={applyBulk}>
                {bulkBusy ? <Spinner /> : t("menu.bulkApply")}
              </button>
            </div>
          )}
        </div>
      </div>

      {editItem && cats.data && (
        <ItemModal
          item={editItem}
          categories={cats.data}
          onClose={() => setEditItem(null)}
          onSaved={(saved) => {
            items.setData((xs) => (xs ? (xs.some((x) => x.id === saved.id) ? xs.map((x) => (x.id === saved.id ? saved : x)) : [saved, ...xs]) : [saved]));
            cats.reload(true);
            setEditItem(null);
          }}
        />
      )}
      {editCat && <CategoryModal cat={editCat} onClose={() => setEditCat(null)} onSaved={() => { cats.reload(true); setEditCat(null); }} />}
    </div>
  );
}

function CategoryModal({ cat, onClose, onSaved }: { cat: Partial<Category>; onClose: () => void; onSaved: () => void }) {
  const t = useT();
  const toast = useToast();
  const [title, setTitle] = useState(cat.title ?? "");
  const [busy, setBusy] = useState(false);
  const save = async () => {
    setBusy(true);
    try {
      if (cat.id) await api.patch(`/admin/menu/categories/${cat.id}`, { title });
      else await api.post("/admin/menu/categories", { title });
      toast.ok(t("savedLive"));
      onSaved();
    } catch (e) {
      toast.err(e);
    } finally {
      setBusy(false);
    }
  };
  return (
    <Modal title={cat.id ? t("menu.editCat") : t("menu.addCat")} onClose={onClose}
      footer={<><button className="btn" onClick={onClose}>{t("cancel")}</button><button className="btn primary" disabled={busy || !title.trim()} onClick={save}>{busy ? <Spinner /> : t("save")}</button></>}>
      <form onSubmit={(e) => { e.preventDefault(); if (title.trim()) save(); }}>
        <Field label={t("title")}><input className="input" autoFocus value={title} onChange={(e) => setTitle(e.target.value)} /></Field>
      </form>
    </Modal>
  );
}

function ItemModal({ item, categories, onClose, onSaved }: { item: Partial<MenuItem>; categories: Category[]; onClose: () => void; onSaved: (i: MenuItem) => void }) {
  const t = useT();
  const toast = useToast();
  const [f, setF] = useState<Partial<MenuItem>>(item);
  const [busy, setBusy] = useState(false);
  const [uploading, setUploading] = useState(false);
  const [imgMode, setImgMode] = useState<"upload" | "app" | "url">("upload");
  const fileRef = useRef<HTMLInputElement>(null);
  const gallery = useAsync(() => fetch("/assets/images/index.json").then((r) => r.json() as Promise<string[]>).catch(() => []), []);
  const set = <K extends keyof MenuItem>(k: K, v: MenuItem[K]) => setF((x) => ({ ...x, [k]: v }));
  const src = imageSrc(f.imageUrl);

  const onFile = async (file?: File) => {
    if (!file) return;
    setUploading(true);
    try {
      set("imageUrl", await uploadImage(file));
    } catch (e) {
      toast.err(e);
    } finally {
      setUploading(false);
    }
  };

  const valid = !!f.title?.trim() && f.basePrice !== undefined && String(f.basePrice) !== "" && Number(f.basePrice) >= 0 && !!f.categoryId;

  const save = async () => {
    setBusy(true);
    const body = {
      title: f.title, categoryId: Number(f.categoryId), basePrice: Number(f.basePrice), description: f.description ?? null,
      imageUrl: f.imageUrl ?? null, isActive: !!f.isActive, isPopular: !!f.isPopular, iikoProductId: f.iikoProductId ?? null,
    };
    try {
      const r = item.id ? await api.patch<{ data: MenuItem }>(`/admin/menu/items/${item.id}`, body) : await api.post<{ data: MenuItem }>("/admin/menu/items", body);
      toast.ok(t("savedLive"));
      onSaved(r.data);
    } catch (e) {
      toast.err(e);
    } finally {
      setBusy(false);
    }
  };

  return (
    <Modal wide title={item.id ? t("menu.editItem") : t("menu.addItem")} onClose={onClose}
      footer={<><button className="btn" onClick={onClose}>{t("cancel")}</button><button className="btn primary" disabled={busy || uploading || !valid} onClick={save}>{busy ? <Spinner /> : t("save")}</button></>}>
      <div className="form-grid">
        <Field label={t("title")} full><input className="input" autoFocus value={f.title ?? ""} onChange={(e) => set("title", e.target.value)} /></Field>
        <Field label={t("category")}>
          <select className="select" value={f.categoryId ?? ""} onChange={(e) => set("categoryId", Number(e.target.value))}>
            {categories.map((c) => <option key={c.id} value={c.id}>{c.title}</option>)}
          </select>
        </Field>
        <Field label={t("price") + " (₽)"}>
          <input className="input" type="number" min={0} step="1" value={f.basePrice ?? ""} onChange={(e) => set("basePrice", e.target.value === "" ? (undefined as any) : Number(e.target.value))} />
        </Field>
        <Field label={t("description")} full><textarea className="textarea" value={f.description ?? ""} onChange={(e) => set("description", e.target.value)} /></Field>

        <div className="field full">
          <span>{t("photo")}</span>
          <div className="img-edit">
            {src ? <img className="preview" src={src} alt="" /> : <div className="preview center" style={{ padding: 0 }}><Icon name="image" size={30} /></div>}
            <div style={{ flex: 1, display: "grid", gap: 10, minWidth: 0 }}>
              <Seg value={imgMode} onChange={setImgMode} options={[{ value: "upload", label: t("menu.upload") }, { value: "app", label: t("menu.fromApp") }, { value: "url", label: "URL" }]} />
              {imgMode === "upload" && (
                <div className="row">
                  <input ref={fileRef} type="file" accept="image/jpeg,image/png,image/webp" hidden onChange={(e) => onFile(e.target.files?.[0])} />
                  <button className="btn" disabled={uploading} onClick={() => fileRef.current?.click()}>{uploading ? <Spinner /> : <Icon name="upload" size={16} />}{t("menu.choosePhoto")}</button>
                  {f.imageUrl && <button className="btn ghost danger sm" onClick={() => set("imageUrl", null)}>{t("remove")}</button>}
                </div>
              )}
              {imgMode === "url" && <input className="input" placeholder="https://…" value={f.imageUrl ?? ""} onChange={(e) => set("imageUrl", e.target.value || null)} />}
              {imgMode === "app" && (
                <div className="gallery">
                  {(gallery.data ?? []).map((p) => (
                    <button key={p} type="button" className={f.imageUrl === p ? "on" : ""} onClick={() => set("imageUrl", p)} title={p}>
                      <img src={"/" + p} alt="" loading="lazy" />
                    </button>
                  ))}
                </div>
              )}
            </div>
          </div>
        </div>

        <div className="row full" style={{ gap: 24 }}>
          <Toggle checked={!!f.isActive} onChange={(v) => set("isActive", v)} label={t("menu.inApp")} />
          <Toggle checked={!!f.isPopular} onChange={(v) => set("isPopular", v)} label={t("menu.popular")} />
        </div>
        <Field label={t("menu.iiko")} hint={t("menu.iikoHint")} full>
          <input className="input" value={f.iikoProductId ?? ""} onChange={(e) => set("iikoProductId", e.target.value || null)} />
        </Field>
      </div>
    </Modal>
  );
}
