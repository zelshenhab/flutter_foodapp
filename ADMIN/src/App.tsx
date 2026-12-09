import { lazy, Suspense, useEffect, useState } from "react";
import { api, session, setLogoutHandler, User } from "./api";
import { Lang, useLang, useT } from "./i18n";
import { Avatar, Icon, Loading } from "./ui";
import Login from "./pages/Login";

const Overview = lazy(() => import("./pages/Overview"));
const Orders = lazy(() => import("./pages/Orders"));
const Menu = lazy(() => import("./pages/Menu"));
const Promos = lazy(() => import("./pages/Promos"));
const Users = lazy(() => import("./pages/Users"));
const Branches = lazy(() => import("./pages/Branches"));
const Support = lazy(() => import("./pages/Support"));
const Settings = lazy(() => import("./pages/Settings"));

const PAGES = [
  { id: "overview", icon: "overview", el: Overview },
  { id: "orders", icon: "orders", el: Orders },
  { id: "menu", icon: "menu", el: Menu },
  { id: "promos", icon: "promo", el: Promos },
  { id: "users", icon: "users", el: Users },
  { id: "branches", icon: "branch", el: Branches },
  { id: "support", icon: "support", el: Support },
  { id: "settings", icon: "settings", el: Settings },
] as const;

type PageId = (typeof PAGES)[number]["id"];

function useHashPage(): [PageId, (p: PageId) => void] {
  const read = () => {
    const h = location.hash.replace(/^#\/?/, "") as PageId;
    return PAGES.some((p) => p.id === h) ? h : "overview";
  };
  const [page, setPage] = useState<PageId>(read);
  useEffect(() => {
    const on = () => setPage(read());
    window.addEventListener("hashchange", on);
    return () => window.removeEventListener("hashchange", on);
  }, []);
  return [page, (p) => (location.hash = `/${p}`)];
}

export default function App() {
  const [me, setMe] = useState<User | null>(null);
  const [checking, setChecking] = useState(!!session.access);

  useEffect(() => {
    setLogoutHandler(() => setMe(null));
    if (!session.access) return;
    api.get<{ user: User }>("/admin/auth/me")
      .then((r) => setMe(r.user))
      .catch(() => session.clear())
      .finally(() => setChecking(false));
  }, []);

  if (checking) return <Loading />;
  if (!me) return <Login onDone={setMe} />;
  return <Shell me={me} onLogout={() => { session.clear(); setMe(null); }} />;
}

function Shell({ me, onLogout }: { me: User; onLogout: () => void }) {
  const t = useT();
  const { lang, setLang } = useLang();
  const [page, go] = useHashPage();
  const [navOpen, setNavOpen] = useState(false);
  const [activeOrders, setActiveOrders] = useState(0);

  // Badge with orders the kitchen still has to handle (refreshed every 20s).
  useEffect(() => {
    let stop = false;
    const tick = () =>
      document.visibilityState === "visible" &&
      api.get<{ activeCount: number }>("/admin/orders?limit=1").then((r) => !stop && setActiveOrders(r.activeCount)).catch(() => {});
    tick();
    const id = setInterval(tick, 20000);
    const onEvt = (e: Event) => setActiveOrders((e as CustomEvent<number>).detail);
    window.addEventListener("active-orders", onEvt);
    return () => { stop = true; clearInterval(id); window.removeEventListener("active-orders", onEvt); };
  }, []);

  useEffect(() => {
    document.title = `${activeOrders ? `(${activeOrders}) ` : ""}${t(`nav.${page}`)} · Adam&Eva Admin`;
  }, [page, activeOrders, t]);

  const Current = PAGES.find((p) => p.id === page)!.el;

  return (
    <div className={`shell ${navOpen ? "nav-open" : ""}`}>
      <aside className="sidebar">
        <div className="brand">
          <span className="logo-mask" />
          <div>Adam&Eva<small>{t("adminPanel")}</small></div>
        </div>
        {PAGES.map((p) => (
          <button key={p.id} className={`nav-item ${page === p.id ? "active" : ""}`} onClick={() => { go(p.id); setNavOpen(false); }}>
            <Icon name={p.icon} />
            {t(`nav.${p.id}`)}
            {p.id === "orders" && activeOrders > 0 && <span className="nav-badge" key={activeOrders}>{activeOrders}</span>}
          </button>
        ))}
        <div className="sidebar-foot">
          <div className="row" style={{ padding: "0 6px" }}>
            <Icon name="globe" size={16} />
            <select className="select" style={{ height: 34, flex: 1 }} value={lang} onChange={(e) => setLang(e.target.value as Lang)}>
              <option value="ru">Русский</option>
              <option value="en">English</option>
              <option value="ar">العربية</option>
            </select>
          </div>
          <div className="me">
            <Avatar name={me.name} email={me.email} />
            <div>
              <b>{me.name || t("admin")}</b>
              <span>{me.email}</span>
            </div>
          </div>
          <button className="nav-item" onClick={onLogout}><Icon name="logout" />{t("logout")}</button>
        </div>
      </aside>
      {navOpen && <div className="overlay" style={{ zIndex: 35 }} onClick={() => setNavOpen(false)} />}
      <main className="main">
        <div className="topbar">
          <button className="btn ghost icon" onClick={() => setNavOpen(true)} aria-label="menu"><Icon name="burger" /></button>
          <b>{t(`nav.${page}`)}</b>
        </div>
        <Suspense fallback={<Loading />}>
          <Current key={page} />
        </Suspense>
      </main>
    </div>
  );
}
