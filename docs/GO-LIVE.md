# Go live: reeyantripholidays.com — the whole thing, step by step

One folder. One domain. One file to upload.

Follow the stages in order. Each one ends with a **✅ Check** — do not move on until you see it.
Set aside about an hour for the first time. Afterwards, publishing a change takes five minutes.

## What you end up with

| Address | What it is |
|---|---|
| **https://reeyantripholidays.com** | your public website |
| **https://reeyantripholidays.com/admin** | your office panel — packages, prices, photos, enquiries, bookings, invoices |

Both live in the **same folder** on the server: `public_html`. There is no second website to create
and no `admin.` subdomain to set up.

## What you need in front of you

| | |
|---|---|
| On your Mac | this project folder, with `npm` working |
| The database file | `backend/database/install.sql` — already made |
| A MySQL database | empty, created in your hosting control panel, with its username and password |
| Your password manager | for the database password, three random codes and your license key |

> **Secrets are not written in this guide, on purpose.** The database password, the three long random
> codes (`SETUP_TOKEN`, `API_READ_KEY`, `NEXT_REVALIDATE_SECRET`) and your license key belong in your
> password manager — never in a file in this project, because anything here can end up on GitHub.
> Each random code should be 32 characters or more, letters and numbers only.

---

# ⚠️ The one rule that must never be broken

> ## Extract the zip **over** `public_html`. **Never empty that folder first.**
>
> Two things live **only** on the server and are **not** in the zip:
>
> - **`public_html/admin/.env`** — your settings and your database password
> - **`public_html/admin/uploads/`** — every photo you ever uploaded through the panel
>
> They are left out of the zip deliberately, so that re-publishing the website cannot overwrite them.
> If you delete the contents of `public_html` before extracting, **both are gone for good.** No
> backup of them exists anywhere else. Your panel stops working and your photos are lost.
>
> So, every single time: **upload → Extract → overwrite / merge.** Never "select all → delete".

You will see this rule again at the end, where you will actually need it.

---

# Stage 1 — Import the database

One file, one import.

1. Open your hosting control panel → **Databases** → **phpMyAdmin** for your database.
2. Click the database name in the left column so it is selected.
3. Open the **Import** tab → **Choose File** → pick `backend/database/install.sql` from this project.
4. Check that **Character set of the file** says **`utf-8`**. If it says anything else, change it.
   Get this wrong and the `—` and `•` characters turn into `â€¢` all over your website, quotations
   and invoices.
5. Click **Go** and wait for the green success message.

**✅ Check:** click the database name, then **Structure**. You should see **32 tables**, and the
`packages` table should show **8 rows**.

> Import this into an **empty** database only. It drops and recreates its tables, so never run it
> again on a database you have already started using — it would wipe your real bookings.

---

# Stage 2 — Build the single zip on your Mac

In **Terminal**, inside the project folder, run this as **one line**:

```bash
npm run build
```

Those two addresses are not optional:

- the first is where the build **reads** your packages, prices, destinations, reviews and FAQs from
- the second is where the **contact form** sends enquiries from the visitor's browser

Leave them out and the build still finishes, but with **sample content** baked in and a contact form
that saves nothing. The script prints a warning if they are missing — read it.

Keep that command in a note on your Mac. You will paste it every time you publish a change.

It finishes with something like:

```
[build] Done — 22 pages, 441 files, 27.7 MB.  Admin panel included: yes, at /admin
               Upload this ONE file and extract it in public_html:
               .../dist/website.zip (18.0 MB)
               Extract it OVER public_html. Never empty that folder first —
               admin/.env and the photos in admin/uploads/ live only on the server.
```

**✅ Check:** the line says **Admin panel included: yes, at /admin**, and you now have a file
`dist/website.zip` of roughly **18 MB**. If it says *NO — website only*, stop: the panel was not
packed in, and uploading now would give you a website with no office panel.

> On this very first build the panel is not online yet, so there is nothing for the build to read —
> it uses the sample content that ships with the project. That is fine. Once you are signed in and
> your real packages and prices are in the panel, you run the same command again (see
> **Publishing a change**, at the end) and your real content gets baked in.

---

# Stage 3 — Upload the zip into `public_html`

1. In your hosting control panel, open the **file manager for reeyantripholidays.com**. It opens
   inside a folder called **`public_html`** — that is the website's folder.
2. Turn on **Show hidden files** (usually a gear or settings icon). You need to see files whose name
   starts with a dot, such as `.htaccess`.
3. **If this is a brand new, empty site** and the only things in `public_html` are the host's
   placeholder files (`default.php`, `index.html`), delete just those two files.
   **If the website is already live, delete nothing.** Go straight to the next step.
4. **Upload** `dist/website.zip` into `public_html`.
5. Right-click it → **Extract** → into the **current folder**. If you are asked about existing
   files, choose **overwrite / merge** — never "delete first".
6. Delete `website.zip` when it has finished extracting.

**✅ Check:** `public_html` now contains, directly inside it:

```
public_html/
├── index.html        ← the home page
├── .htaccess         ← hidden; makes /packages/... work
├── _next/            ← the website's styles and scripts
├── images/
├── packages/
└── admin/            ← the office panel
    ├── index.php
    ├── .htaccess
    ├── app/  bin/  config/  database/  storage/
    └── assets/  uploads/
```

There must be **no `out` folder** in between. If you see `public_html/out/index.html`, you extracted
one level too deep — move everything up one level.

---

# Stage 4 — Create the settings file

The panel needs one settings file. It must sit at **`public_html/admin/.env`** — inside `admin`, next
to `index.php`.

1. In the file manager, open `public_html/admin`.
2. Right-click **`.env.example`** → **Copy**, into the same folder, and rename the copy to exactly
   **`.env`** (a dot, then `e`, `n`, `v`, nothing after it).
3. Right-click `.env` → **Edit**, and fill in these lines:

```ini
APP_BASE_PATH=/admin        ← must stay exactly this, or every link in the panel breaks
DB_HOST=localhost
DB_NAME=                    ← your database name, exactly as the control panel shows it
DB_USER=                    ← your database username, exactly as shown
DB_PASS=                    ← your database password
SETUP_TOKEN=                ← random code #1 (you delete this line again in Stage 7)
API_READ_KEY=               ← random code #2
NEXT_REVALIDATE_SECRET=     ← random code #3
ENQUIRY_NOTIFY_EMAIL=reyaantripholidaytravel@gmail.com
```

Everything else in the file is already set correctly for this domain. **Save.**

4. Right-click `.env` → **Permissions** → **600** (or **640**), so only your own account can read it.
   If the panel later complains about the database, set it back to **644**.

**✅ Check:** `public_html/admin/.env` exists, and `APP_BASE_PATH=/admin` is in it. Database name,
user and password are copied exactly — including the `u123456789_` prefix your host adds.

---

# Stage 5 — PHP version, extensions and permissions

### 5a. PHP

Open **PHP settings** for this website (often under *Advanced → PHP Configuration*).

- **Version:** **8.2 or newer**. 8.3 and 8.4 are fine too.
- **Extensions** — tick all of these and save:

| Extension | Why it is needed |
|---|---|
| **`sodium`** | checks your license key. Without it, Pro and Premium cannot be unlocked |
| `pdo_mysql` | talks to the database |
| `mbstring` | handles text in any language |
| `json` | the panel's data format |
| `fileinfo` | checks that an upload really is a photo |
| `gd` | resizes photos and converts them to WebP |

### 5b. Permissions

In the file manager, right-click **`public_html/admin/storage`** → **Permissions** → **755**, and
apply to sub-folders if offered. Do the same for **`public_html/admin/uploads`**.

Never use 777.

**✅ Check:** your PHP version reads 8.2 or higher and `sodium` is ticked. `storage` and `uploads`
both show **755**.

---

# Stage 6 — SSL (the padlock)

1. Open **Security → SSL** for reeyantripholidays.com and install the certificate.
2. Wait until the status says **Active**. This can take a few minutes.
3. Open `https://reeyantripholidays.com` — you should see a padlock in the address bar.

Sending `http://` visitors to `https://` needs nothing from you — `public_html/.htaccess` already
does it, and because it ships that way it keeps working after every re-upload. There is no file to
edit and nothing to remember.

> If the site ever refuses to load right after the very first upload, with the browser saying it
> redirected too many times, the certificate is not Active yet. Wait for it, then reload. It settles
> by itself; do not start editing `.htaccess`.

**✅ Check:** open each of these. Every one must say **Not Found** or **Forbidden**, and must never
show you any text from the file:

- `https://reeyantripholidays.com/admin/.env`
- `https://reeyantripholidays.com/admin/app/routes.php`
- `https://reeyantripholidays.com/admin/config/business.php`

If any of them shows file contents, stop and tell your developer. Do not put real data in yet.

---

# Stage 7 — Your login and your license key

1. Open this address, with your random code #1 in place of `<SETUP_TOKEN>`:

   `https://reeyantripholidays.com/admin/setup?token=<SETUP_TOKEN>`

2. Create your owner account: your name, your email and a strong password (16 characters or more,
   from your password manager).
3. **Go back to `public_html/admin/.env` and delete the whole `SETUP_TOKEN=` line.** Save.
   This closes the door behind you. The setup page stops working, which is exactly what you want.
4. Sign in at `https://reeyantripholidays.com/admin`.
5. Open **Plan & upgrade** in the left menu, paste your license key, and click **Activate**.

**✅ Check:** the panel says **Premium**, and the left menu shows everything with no padlock icons —
Customers, Quotations, Bookings, Invoices, Vendors, Reports, Activity log, Backup.
Re-opening the `/admin/setup?token=…` link now says **Not found**.

---

# Stage 8 — Check everything, end to end

| Open this | What you should see |
|---|---|
| `https://reeyantripholidays.com` | the home page, photos, the 3D globe, and a padlock |
| `/packages/kashmir-paradise` | the package page opens directly — this proves `.htaccess` arrived |
| `/sitemap.xml` and `/robots.txt` | your real domain inside, not a placeholder |
| `/anything-nonsense` | your own 404 page, not the host's |
| `/admin` | the sign-in page, then your dashboard |
| `/admin/api/v1/health` | `{"ok":true, …}`. If it says `false`, the database lines in `.env` are wrong |
| `/admin/api/v1/packages` | a list of your packages |

Then test the full loop:

1. **Send a test enquiry** from the contact page on the website.
   It should appear in the panel under **Enquiries** within a few seconds. Delete it afterwards.
   If it never arrives, open `public_html/admin/.env` and check that `API_ALLOWED_ORIGINS` lists
   `https://reeyantripholidays.com`.
2. **Upload a photo** to any package in the panel and save. It lands in
   `public_html/admin/uploads/` — the folder that the critical rule protects.
3. **Change a price** in the panel and save. The website still shows the old price: that is correct
   and expected. Prices on the website update when you publish, which is the last section of this
   guide.

**✅ Check:** the test enquiry arrived in **Enquiries**, and the health address said `"ok":true`.

---

# Stage 9 — Before you share the address

Do all of these before you tell a single customer the web address.

- [ ] **Business details** → put in your **real GSTIN** and **real bank account details**. The ones
      that ship with the project are made up, and they print on every quotation and invoice you send.
- [ ] **Delete any practice records.** If you tried out the panel before launch — test customers,
      bookings, payments, invoices or enquiries — remove them now, so your reports start from zero.
      Your packages, destinations, reviews and FAQs are real content: keep those.
- [ ] **Team & roles** → create a separate login for each staff member. Never share the owner
      password. Remove the login when someone leaves.
- [ ] **Backup & export** → take one backup from the panel now, and switch on your host's automatic
      backups. A database export from phpMyAdmin is a good extra copy to keep off the server.
- [ ] Put `license-keys/rth-license-private.key` (it exists only on your Mac) into your password
      manager, and keep a copy of your `.env` values there too.
- [ ] Check `APP_DEBUG=false` in `public_html/admin/.env`, and that `SETUP_TOKEN` is gone.

---

# Publishing a change — the routine

Everything you type into the panel is saved on the server straight away. But the **website** is a set
of finished pages, built on your Mac. So when you change something that visitors see, you publish
the website again.

### Three steps, about five minutes

**1. Edit in the panel** at `https://reeyantripholidays.com/admin` — packages, prices, photos,
destinations, reviews, FAQs, phone numbers.

**2. Build on your Mac** — paste the same one line as before:

```bash
npm run build
```

**3. Upload `dist/website.zip`** into `public_html` → right-click → **Extract** → **overwrite /
merge** → delete the zip.

> ## ⚠️ Step 3 again, because it matters more than anything else in this guide
>
> **Extract the zip OVER the existing `public_html`. NEVER empty that folder first.**
>
> `public_html/admin/.env` (your settings and database password) and
> `public_html/admin/uploads/` (every photo you have uploaded) exist **only on the server**.
> They are not in the zip. If you empty `public_html`, they are destroyed permanently.
>
> Upload → Extract → overwrite. Never "select all → delete".

**✅ Check after publishing:** open the page you changed and refresh it (hold Shift while clicking
reload). The new price, photo or wording should be there. Sign in to `/admin` to confirm the panel
still works and your photos are still showing.

### What does **not** need publishing

Leads, enquiries, customers, bookings, quotations, invoices, payments, vendors and reports all live
in the database. They are always up to date the moment you save them. **Nothing to build, nothing to
upload.** Publishing is only for the public website's pages.

### If the design or wording built into the site changes

Same three steps. Your developer changes the code, then you build and upload exactly as above.

### If the domain ever changes

Three places, in this order: `src/data/site.ts` (the `url` line) on your Mac, then
`public_html/admin/.env`, then build and upload again.

---

# Where the panel's own files sit

Worth knowing, in one paragraph, so nothing surprises you later.

Because the panel lives inside the website's folder, its program folders (`app`, `bin`, `config`,
`database`, `storage`) and its `.env` are inside `public_html/admin/` — that is, inside the part of
the server the internet can reach. They are blocked from the outside by
**`public_html/admin/.htaccess`**, which denies any address starting with `app`, `bin`, `config`,
`database` or `storage`, denies every file whose name starts with a dot, and separately denies
`.env` by name in a way that works even if the host's rewrite module is switched off. This was
tested and verified working before launch — that is the ✅ Check in Stage 6, and you can repeat it
any time.

**Do not delete or edit `public_html/admin/.htaccess`.** It is what keeps those folders private. It
comes in the zip, so it is replaced with the correct version every time you publish.

> The alternative is to run the panel on its own subdomain, where those folders sit outside the web
> root entirely. That is a two-site setup and more work to run; it is documented in
> [DEPLOY-HOSTINGER.md](DEPLOY-HOSTINGER.md) if you ever want it.

---

# If something goes wrong

| What you see | What to check first |
|---|---|
| **500 / "Something went wrong"** at `/admin` | `public_html/admin/storage/logs/php-error.log` in the file manager — read the last few lines. Usually a typo in `.env`, PHP older than 8.2, a missing extension, or `storage` not writable |
| `/admin/api/v1/health` says `"ok":false` | `DB_NAME`, `DB_USER`, `DB_PASS` in `.env`. `DB_HOST` must be `localhost` |
| **403 Forbidden** on the whole site | `public_html` has no `index.html`, or `.htaccess` did not arrive — turn on *Show hidden files* and check |
| `/packages/kashmir-paradise` says **Not Found** | `public_html/.htaccess` is missing. Re-upload and extract the zip |
| Every link in the panel is broken | `APP_BASE_PATH=/admin` is missing from `public_html/admin/.env` |
| A new photo does not show on the website | You have not published yet — run the three steps above |
| The contact form does nothing | `API_ALLOWED_ORIGINS` in `.env` must list `https://reeyantripholidays.com` |
| **"Too many failed attempts"** signing in | Five wrong passwords pauses the account for 15 minutes. Wait |

Longer troubleshooting tables are in [DEPLOY-HOSTINGER.md, Part F](DEPLOY-HOSTINGER.md#part-f-troubleshooting).
Day-to-day use of the panel is in [ADMIN-USER-GUIDE.md](ADMIN-USER-GUIDE.md).
