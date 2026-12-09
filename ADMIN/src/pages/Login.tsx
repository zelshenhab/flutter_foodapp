import { FormEvent, useState } from "react";
import { api, ApiError, session, User } from "../api";
import { Lang, useLang, useT } from "../i18n";
import { errorText, Icon, Spinner } from "../ui";

export default function Login({ onDone }: { onDone: (u: User) => void }) {
  const t = useT();
  const { lang, setLang } = useLang();
  const [email, setEmail] = useState("");
  const [code, setCode] = useState("");
  const [requestId, setRequestId] = useState<string | null>(null);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [shake, setShake] = useState(0);

  const fail = (e: unknown) => {
    setError(e instanceof ApiError && e.status === 403 ? t("login.notAdmin") : errorText(e, t));
    setShake((n) => n + 1);
  };

  const sendCode = async (e?: FormEvent) => {
    e?.preventDefault();
    if (!email.trim()) return;
    setBusy(true);
    setError(null);
    try {
      const r = await api.post<{ requestId: string }>("/admin/auth/request", { email: email.trim() });
      setRequestId(r.requestId);
      setCode("");
    } catch (err) {
      fail(err);
    } finally {
      setBusy(false);
    }
  };

  const verify = async (value = code) => {
    if (!requestId || value.length < 6) return;
    setBusy(true);
    setError(null);
    try {
      const r = await api.post<{ accessToken: string; refreshToken: string; user: User }>("/admin/auth/verify", {
        email: email.trim(),
        requestId,
        code: value,
      });
      session.save(r.accessToken, r.refreshToken);
      onDone(r.user);
    } catch (err) {
      fail(err);
      setCode("");
    } finally {
      setBusy(false);
    }
  };

  return (
    <div className="login">
      <form className="card" key={shake} onSubmit={(e) => { e.preventDefault(); requestId ? verify() : sendCode(); }} style={shake ? { animation: "shake .4s" } : undefined}>
        <span className="logo-mask" />
        <div style={{ textAlign: "center" }}>
          <h1>{t("login.title")}</h1>
          <div className="muted" style={{ marginTop: 6 }}>{requestId ? t("login.codeSent", { email }) : t("login.subtitle")}</div>
        </div>

        {!requestId ? (
          <label className="field">
            <span>{t("email")}</span>
            <input className="input" type="email" autoFocus autoComplete="email" value={email} onChange={(e) => setEmail(e.target.value)} placeholder="admin@example.com" />
          </label>
        ) : (
          <input
            className="input otp"
            inputMode="numeric"
            autoComplete="one-time-code"
            autoFocus
            maxLength={6}
            value={code}
            placeholder="••••••"
            onChange={(e) => {
              const v = e.target.value.replace(/\D/g, "").slice(0, 6);
              setCode(v);
              if (v.length === 6) verify(v);
            }}
          />
        )}

        {error && <div className="banner error" style={{ margin: 0 }}><Icon name="alert" />{error}</div>}

        <button className="btn primary" style={{ height: 44 }} disabled={busy || (!requestId ? !email.trim() : code.length < 6)}>
          {busy ? <Spinner /> : requestId ? t("login.signIn") : t("login.getCode")}
        </button>

        {requestId && (
          <div className="row" style={{ justifyContent: "space-between" }}>
            <button type="button" className="btn ghost sm" onClick={() => { setRequestId(null); setError(null); }}>{t("login.changeEmail")}</button>
            <button type="button" className="btn ghost sm" disabled={busy} onClick={() => sendCode()}>{t("login.resend")}</button>
          </div>
        )}

        <select className="select" style={{ height: 34, width: "auto", justifySelf: "center" }} value={lang} onChange={(e) => setLang(e.target.value as Lang)}>
          <option value="ru">Русский</option>
          <option value="en">English</option>
          <option value="ar">العربية</option>
        </select>
      </form>
    </div>
  );
}
