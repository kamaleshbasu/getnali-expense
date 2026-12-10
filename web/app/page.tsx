const APK_URL =
  process.env.NEXT_PUBLIC_APK_URL ??
  "https://github.com/kamaleshbasu/getnali-expense/releases/latest/download/nali-expenses.apk";

const features = [
  {
    title: "Snap or upload",
    body: "Camera, screenshots, photos or PDF receipts. Merchant, date, items, tax, tip and total are read for you.",
  },
  {
    title: "Checked, not guessed",
    body: "Totals are verified line by line. Mismatches and likely duplicates are flagged for a quick review.",
  },
  {
    title: "Every currency",
    body: "Each receipt keeps its own currency, with a combined total in your base currency.",
  },
  {
    title: "Clear dashboard",
    body: "Spend and tax by month, category breakdown, six-month trend and top merchants.",
  },
  {
    title: "Share with your team",
    body: "Invite people by email. Their receipts land in your app, tagged with who sent them.",
  },
  {
    title: "Export anywhere",
    body: "Excel, plus Xero, QuickBooks Online, Zoho Books, Sage, Holded and Alegra formats.",
  },
];

export default function Home() {
  return (
    <main>
      <header className="bar">
        <div className="wrap bar-inner">
          <span className="brand">
            <img src="/logo.svg" alt="" width={28} height={28} />
            nali expenses
          </span>
          <a className="bar-link" href="#invited">
            Got an invite?
          </a>
        </div>
      </header>

      <section className="hero wrap">
        <p className="label">RECEIPT TRACKER FOR IOS AND ANDROID</p>
        <h1>Snap a receipt. See where the money went.</h1>
        <p className="lede">
          nali expenses reads your receipts with AI, keeps them on your phone, and turns them into a
          clear picture of spending by month, category and currency.
        </p>

        <div className="stores" id="download">
          <a className="btn primary" href={APK_URL} download>
            <AndroidIcon />
            Download for Android (APK)
          </a>
          <span className="btn soon" aria-disabled="true">
            <AppleIcon />
            App Store
            <span className="chip">coming soon</span>
          </span>
          <span className="btn soon" aria-disabled="true">
            <PlayIcon />
            Google Play
            <span className="chip">coming soon</span>
          </span>
        </div>
        <p className="hint">
          On Android, allow installs from your browser when asked.
        </p>
      </section>

      <section className="wrap" id="invited">
        <div className="invite">
          <p className="label on-dark">INVITED BY SOMEONE?</p>
          <h2>Install the app and sign in with the email address you were invited with.</h2>
          <ol>
            <li>Download and install the app using the button above.</li>
            <li>Open it and sign in with the same email address the invite was sent to.</li>
            <li>Receipts you add are shared with the person who invited you.</li>
          </ol>
        </div>
      </section>

      <section className="wrap features">
        <p className="label">WHAT IT DOES</p>
        <div className="grid">
          {features.map((f) => (
            <article className="card" key={f.title}>
              <h3>{f.title}</h3>
              <p>{f.body}</p>
            </article>
          ))}
        </div>
      </section>

      <section className="wrap privacy">
        <div className="card mint">
          <h3>Your receipts stay yours</h3>
          <p>
            Receipts are stored on your phone. They are only sent to the AI provider you choose, with
            your own key, after you agree. Shared receipts go only to the person who invited you.
          </p>
        </div>
      </section>

      <footer className="wrap foot">
        <span>© {new Date().getFullYear()} Nali</span>
        <a href="https://getnali.com">getnali.com</a>
      </footer>
    </main>
  );
}

function AndroidIcon() {
  return (
    <svg viewBox="0 0 24 24" width="20" height="20" aria-hidden="true" fill="currentColor">
      <path d="M17.6 9.48l1.84-3.18a.4.4 0 0 0-.69-.4l-1.86 3.22A11.4 11.4 0 0 0 12 8.1c-1.77 0-3.43.38-4.89 1.02L5.25 5.9a.4.4 0 1 0-.69.4L6.4 9.48A10.8 10.8 0 0 0 1 18h22a10.8 10.8 0 0 0-5.4-8.52zM7 15.25a1.25 1.25 0 1 1 0-2.5 1.25 1.25 0 0 1 0 2.5zm10 0a1.25 1.25 0 1 1 0-2.5 1.25 1.25 0 0 1 0 2.5z" />
    </svg>
  );
}

function AppleIcon() {
  return (
    <svg viewBox="0 0 24 24" width="20" height="20" aria-hidden="true" fill="currentColor">
      <path d="M16.37 12.6c-.02-2.3 1.88-3.4 1.97-3.46-1.07-1.57-2.74-1.78-3.33-1.8-1.42-.15-2.77.83-3.49.83-.72 0-1.83-.81-3.01-.79-1.55.02-2.98.9-3.78 2.29-1.61 2.8-.41 6.94 1.16 9.2.77 1.11 1.68 2.36 2.88 2.31 1.16-.05 1.6-.75 3-.75s1.79.75 3.01.72c1.25-.02 2.04-1.13 2.8-2.25.88-1.29 1.24-2.54 1.26-2.6-.03-.01-2.42-.93-2.47-3.7zM14.1 5.86c.64-.77 1.07-1.85.95-2.92-.92.04-2.03.61-2.69 1.38-.59.68-1.11 1.78-.97 2.83 1.02.08 2.07-.52 2.71-1.29z" />
    </svg>
  );
}

function PlayIcon() {
  return (
    <svg viewBox="0 0 24 24" width="20" height="20" aria-hidden="true" fill="currentColor">
      <path d="M3.6 2.2a1 1 0 0 0-.6.92v17.76a1 1 0 0 0 .6.92l9.86-9.8L3.6 2.2zm11.05 8.6l2.68-2.66L5.4 1.4l9.25 9.4zm0 2.4L5.4 22.6l11.93-6.74-2.68-2.66zm5.2-3.2l-2.86-1.62L14.04 12l2.95 2.62 2.86-1.62a1.14 1.14 0 0 0 0-2z" />
    </svg>
  );
}
