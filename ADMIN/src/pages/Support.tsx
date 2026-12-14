import { useState } from "react";
import { api, Ticket } from "../api";
import { ago, dateTime } from "../format";
import { useLang, useT } from "../i18n";
import { Avatar, Chip, Drawer, Empty, ErrorBox, Icon, Seg, Spinner, useAsync, useConfirm, useToast } from "../ui";

export default function Support() {
  const t = useT();
  const { lang } = useLang();
  const [tab, setTab] = useState<"open" | "closed" | "all">("open");
  const [openId, setOpenId] = useState<number | null>(null);
  const { data, setData, error, loading, reload } = useAsync(
    () => api.get<{ data: Ticket[]; needsMigration?: boolean }>(`/admin/support${tab === "all" ? "" : `?status=${tab}`}`),
    [tab],
    { poll: 30000 }
  );
  const open = data?.data.find((x) => x.id === openId) ?? null;

  return (
    <div className="page">
      <div className="page-head">
        <div><h1>{t("nav.support")}</h1><div className="sub">{t("support.sub")}</div></div>
        <div className="grow" />
        <Seg value={tab} onChange={setTab} options={[{ value: "open", label: t("support.open") }, { value: "closed", label: t("support.closed") }, { value: "all", label: t("all") }]} />
      </div>
      {data?.needsMigration && <div className="banner"><Icon name="info" />{t("needsMigration")}</div>}
      {error ? <ErrorBox error={error} onRetry={() => reload()} /> : null}
      <div className="card">
        {loading && !data ? (
          <div style={{ padding: 14, display: "grid", gap: 10 }}>{Array.from({ length: 4 }, (_, i) => <div key={i} className="skeleton" style={{ height: 52 }} />)}</div>
        ) : data?.data.length ? (
          <div className="table-wrap">
            <table>
              <tbody>
                {data.data.map((x) => {
                  const last = x.messages[x.messages.length - 1];
                  const waiting = x.status === "open" && last?.sender === "user";
                  return (
                    <tr key={x.id} className="clickable" onClick={() => setOpenId(x.id)}>
                      <td style={{ width: 52 }}><Avatar name={x.name} email={x.email} /></td>
                      <td>
                        <div className="row" style={{ gap: 8 }}>
                          <b>#{x.id}</b>
                          <Chip>{t(`topic.${x.topic}`)}</Chip>
                          {x.orderId && <OrderLink id={x.orderId} />}
                          {waiting && <Chip color="var(--accent)"><span className="dot pulse" />{t("support.waiting")}</Chip>}
                        </div>
                        {/* The latest message, two lines — enough to know what it's about. */}
                        <div className="muted small clamp2" style={{ maxWidth: 620, marginTop: 4 }}>
                          {last?.sender === "admin" && <span className="strong">{t("support.you")}: </span>}
                          {last?.message ?? x.messages[0]?.message}
                        </div>
                      </td>
                      <td className="hide-sm muted small" style={{ whiteSpace: "nowrap" }}>{x.name || x.email || t("support.guest")}</td>
                      <td className="muted small" style={{ whiteSpace: "nowrap" }} title={dateTime(x.updatedAt, lang)}>{ago(x.updatedAt, lang)}</td>
                    </tr>
                  );
                })}
              </tbody>
            </table>
          </div>
        ) : (
          <Empty icon="support" text={t("support.empty")} />
        )}
      </div>
      {open && (
        <TicketDrawer
          ticket={open}
          onClose={() => setOpenId(null)}
          onChanged={(tk) => setData((d) => d && { ...d, data: tk ? d.data.map((x) => (x.id === tk.id ? tk : x)) : d.data.filter((x) => x.id !== openId) })}
        />
      )}
    </div>
  );
}

function TicketDrawer({ ticket, onClose, onChanged }: { ticket: Ticket; onClose: () => void; onChanged: (t: Ticket | null) => void }) {
  const t = useT();
  const { lang } = useLang();
  const toast = useToast();
  const confirm = useConfirm();
  const [reply, setReply] = useState("");
  const [busy, setBusy] = useState(false);

  const send = async () => {
    setBusy(true);
    try {
      const r = await api.post<{ data: Ticket; emailed: boolean }>(`/admin/support/${ticket.id}/reply`, { message: reply.trim() });
      onChanged(r.data);
      setReply("");
      r.emailed ? toast.ok(t("support.emailed")) : toast.info(t("support.notEmailed"));
    } catch (e) {
      toast.err(e);
    } finally {
      setBusy(false);
    }
  };

  const setStatus = async (status: "open" | "closed") => {
    try {
      const r = await api.patch<{ data: Ticket }>(`/admin/support/${ticket.id}`, { status });
      onChanged(r.data);
      toast.ok(status === "closed" ? t("support.closedDone") : t("support.reopened"));
    } catch (e) {
      toast.err(e);
    }
  };

  const remove = async () => {
    if (!(await confirm({ title: t("support.deleteQ", { id: ticket.id }), ok: t("delete"), danger: true }))) return;
    try {
      await api.del(`/admin/support/${ticket.id}`);
      onChanged(null);
      onClose();
      toast.ok(t("deleted"));
    } catch (e) {
      toast.err(e);
    }
  };

  return (
    <Drawer title={<>#{ticket.id} · {t(`topic.${ticket.topic}`)}</>} onClose={onClose}
      footer={
        <>
          <button className="btn ghost danger icon" onClick={remove} aria-label={t("delete")}><Icon name="trash" size={16} /></button>
          <div style={{ flex: 1 }} />
          {ticket.status === "open"
            ? <button className="btn" onClick={() => setStatus("closed")}><Icon name="check" size={16} />{t("support.close")}</button>
            : <button className="btn" onClick={() => setStatus("open")}>{t("support.reopen")}</button>}
        </>
      }>
      <div style={{ display: "grid", gap: 16 }}>
        <dl className="kv" style={{ margin: 0 }}>
          <dt>{t("customer")}</dt><dd>{ticket.name || "—"}<div className="muted small">{ticket.email || t("support.guest")}</div></dd>
          {ticket.orderId && <><dt>{t("order")}</dt><dd><OrderLink id={ticket.orderId} /></dd></>}
          <dt>{t("created")}</dt><dd>{dateTime(ticket.createdAt, lang)}</dd>
          <dt>{t("status")}</dt><dd><Chip color={ticket.status === "open" ? "var(--accent)" : "var(--muted)"}>{t(`support.${ticket.status}One`)}</Chip></dd>
        </dl>
        <div className="msgs">
          {ticket.messages.map((m, i) => (
            <div key={i} className={`msg ${m.sender}`}>
              {m.message}
              <small>{m.sender === "admin" ? m.author || t("admin") : ticket.name || ticket.email || t("customer")} · {dateTime(m.createdAt, lang)}</small>
            </div>
          ))}
        </div>
        <div className="field">
          <span>{t("support.reply")}</span>
          <QuickReplies onPick={(text) => setReply((r) => (r.trim() ? `${r.trim()}\n\n${text}` : text))} current={reply} />
          <textarea className="textarea" value={reply} onChange={(e) => setReply(e.target.value)} placeholder={ticket.email ? t("support.replyHint", { email: ticket.email }) : t("support.noEmail")} />
          <button className="btn primary" style={{ justifySelf: "end" }} disabled={busy || !reply.trim()} onClick={send}>{busy ? <Spinner /> : <Icon name="send" size={16} />}{t("support.send")}</button>
        </div>
      </div>
    </Drawer>
  );
}

/** "Order #123" that opens the order in Orders (when it's a real order number). */
function OrderLink({ id }: { id: string }) {
  const t = useT();
  const n = Number(String(id).replace(/^#/, ""));
  if (!Number.isInteger(n) || n <= 0) return <span className="muted small">{t("order")} #{id}</span>;
  return (
    <button
      className="linkish small"
      onClick={(e) => {
        e.stopPropagation();
        sessionStorage.setItem("orders_open", String(n));
        location.hash = "/orders";
      }}
    >
      {t("order")} #{n}
    </button>
  );
}

const QR_KEY = "support_quick_replies";

/** Ready answers, one tap to insert. Saved on this device; editable. */
function QuickReplies({ onPick, current }: { onPick: (text: string) => void; current: string }) {
  const t = useT();
  const defaults = [t("support.qr1"), t("support.qr2"), t("support.qr3"), t("support.qr4")];
  const [list, setList] = useState<string[]>(() => {
    try {
      const saved = JSON.parse(localStorage.getItem(QR_KEY) ?? "null");
      return Array.isArray(saved) ? saved : defaults;
    } catch {
      return defaults;
    }
  });
  const save = (next: string[]) => {
    setList(next);
    localStorage.setItem(QR_KEY, JSON.stringify(next));
  };
  return (
    <div className="quick-replies">
      {list.map((q, i) => (
        <span key={i} className="qr">
          <button className="qr-text" title={q} onClick={() => onPick(q)}>{q}</button>
          <button className="qr-x" aria-label={t("delete")} onClick={() => save(list.filter((_, j) => j !== i))}><Icon name="x" size={12} /></button>
        </span>
      ))}
      {current.trim() && !list.includes(current.trim()) && (
        <button className="btn sm ghost" onClick={() => save([...list, current.trim()])}><Icon name="plus" size={14} />{t("support.saveQuick")}</button>
      )}
    </div>
  );
}
