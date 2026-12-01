# What `npm run build` makes, and how to upload it

This page explains the **one zip** that holds the whole product: the public website *and* the office
panel. It is the reference for the build command. The full launch guide — database, settings, SSL,
your login — is [GO-LIVE.md](GO-LIVE.md).

## What you get

One command produces one file to upload.

```
out/                       ← built on your Mac, then zipped for you
├── index.html             the home page
├── .htaccess              hidden; makes /packages/... work
├── _next/  images/  packages/  ...   the rest of the website
└── admin/                 the PHP office panel
    ├── index.php
    ├── .htaccess          keeps the panel's private folders private
    ├── app/ bin/ config/ database/ storage/
    └── assets/  uploads/

dist/website.zip           ← the ONE file you upload (~18 MB, ~441 files)
```

Extract that zip inside `public_html` and you have:

| Address | Served by |
|---|---|
| `https://reeyantripholidays.com` | the finished pages in `public_html` |
| `https://reeyantripholidays.com/admin` | the PHP panel in `public_html/admin` |

The files sit at the **top** of the archive, so extracting it in `public_html` puts `index.html`
straight there — not inside an `out` folder.

## 1. Build it

Run this **on your Mac**, in the project folder, as **one line**:

```bash
npm run build
```

Those two addresses matter:

- `CMS_API_URL` — where the build **reads** your packages, destinations, reviews and FAQs from.
- `NEXT_PUBLIC_CMS_API_URL` — where the **contact form** sends enquiries from the visitor's browser.

Leave them out and the build still succeeds, but with the **sample content** baked in and a contact
form that saves nothing. The script prints a warning if they are missing — read it.

It finishes with something like:

```
[build] Done — 22 pages, 441 files, 27.7 MB.  Admin panel included: yes, at /admin
               Upload this ONE file and extract it in public_html:
               .../dist/website.zip (18.0 MB)
               Extract it OVER public_html. Never empty that folder first —
               admin/.env and the photos in admin/uploads/ live only on the server.
```

Check that line says **Admin panel included: yes, at /admin**. If it says *NO — website only*, the
panel was not packed in and the zip would give you a website with no office panel.

## 2. Upload it

1. Open the file manager for `reeyantripholidays.com`. It opens inside `public_html`.
2. **Upload `dist/website.zip`**, right-click it → **Extract** → into the current folder, choosing
   **overwrite / merge** if asked. Then delete the zip. (One upload instead of 441 files.)
3. Turn on **Show hidden files** and confirm `.htaccess` arrived — without it,
   `/packages/kashmir-paradise` returns "Not Found".

> ## ⚠️ Never empty `public_html` before extracting
>
> `public_html/admin/.env` (your settings and database password) and `public_html/admin/uploads/`
> (every photo uploaded through the panel) exist **only on the server**. They are deliberately left
> out of the zip, so that publishing the website can never overwrite them.
>
> Empty `public_html` and they are destroyed permanently. **Upload → Extract → overwrite.**

## 3. Every time you change content afterwards

1. Edit packages, prices or photos in the panel at `/admin`.
2. Run the build command from step 1 again on your Mac.
3. Upload `dist/website.zip` again and extract it **over** what is there.

There is no step that makes this automatic: the pages are finished files, so they show whatever was
true at the moment they were built. That is the trade for not running Node.js. Leads, bookings,
quotations, invoices and payments are different — they live in the database and are always current,
with nothing to publish.

The full checklist, including what to verify after each stage, is in [GO-LIVE.md](GO-LIVE.md).

---

### For the curious: why the build needs a special command

A bare `next build` cannot produce `out/`. Next.js only writes that folder in `output: "export"`
mode, and it refuses to combine that mode with Partial Prerendering. So `npm run build`
([scripts/build-static.mjs](../scripts/build-static.mjs)) sets `STATIC_EXPORT=1`, which switches
`next.config.ts` into export mode and turns off the image optimizer, and it temporarily hides
`src/app/api/` — a folder of files has no server, so the `/api/revalidate` endpoint cannot exist.
Everything is restored afterwards, even if the build fails.

The same script then builds the PHP panel (`scripts/package-backend.sh`), unpacks it into
`out/admin/`, copies `scripts/website.htaccess` to `out/.htaccess` — which hands every address
starting with `/admin` over to the panel's own rules, untouched — and zips the lot into
`dist/website.zip`.
