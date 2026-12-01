-- ============================================================================
-- Reyaan Trip Holiday — complete database install (schema + starting content)
-- Import this ONE file into an EMPTY database in phpMyAdmin.
-- Character set of the file must be utf-8, or the — and • characters break.
-- Built from schema.sql + seed.sql by scripts/build-install-sql.sh — do not edit by hand.
-- ============================================================================

-- ============================================================================
-- Reyaan Trip Holiday — CMS database schema
-- MySQL 8.0+ / MariaDB 10.6+ (Hostinger) · InnoDB · utf8mb4
-- Import order: schema.sql → seed.sql
-- ============================================================================

SET NAMES utf8mb4;
SET FOREIGN_KEY_CHECKS = 0;

-- ----------------------------------------------------------------------------
-- Admin users
-- ----------------------------------------------------------------------------
DROP TABLE IF EXISTS admins;
CREATE TABLE admins (
  id            INT UNSIGNED NOT NULL AUTO_INCREMENT,
  name          VARCHAR(120) NOT NULL,
  email         VARCHAR(190) NOT NULL,
  password_hash VARCHAR(255) NOT NULL,
  phone         VARCHAR(30) NULL,
  role          VARCHAR(30) NOT NULL DEFAULT 'editor',   -- owner | manager | sales | accounts | editor
  is_active     TINYINT(1) NOT NULL DEFAULT 1,
  last_login_at DATETIME NULL,
  created_at    DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at    DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uq_admins_email (email)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Failed-login throttling (by IP and by email)
DROP TABLE IF EXISTS login_attempts;
CREATE TABLE login_attempts (
  id           BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  ip           VARCHAR(45) NOT NULL,
  email        VARCHAR(190) NOT NULL,
  attempted_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY idx_attempts_ip (ip, attempted_at),
  KEY idx_attempts_email (email, attempted_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ----------------------------------------------------------------------------
-- Destinations
-- ----------------------------------------------------------------------------
DROP TABLE IF EXISTS destinations;
CREATE TABLE destinations (
  id            INT UNSIGNED NOT NULL AUTO_INCREMENT,
  slug          VARCHAR(80)  NOT NULL,
  name          VARCHAR(120) NOT NULL,
  display_name  VARCHAR(120) NOT NULL,
  region        ENUM('kashmir','ladakh','jammu') NOT NULL,
  tagline       VARCHAR(200) NOT NULL DEFAULT '',
  description   TEXT NOT NULL,
  lat           DECIMAL(9,6) NOT NULL,
  lng           DECIMAL(9,6) NOT NULL,
  altitude_m    INT NOT NULL DEFAULT 0,
  best_time     VARCHAR(200) NOT NULL DEFAULT '',
  distance_note VARCHAR(200) NOT NULL DEFAULT '',
  image         VARCHAR(255) NOT NULL DEFAULT '',
  card_image    VARCHAR(255) NULL,
  credit        VARCHAR(120) NOT NULL DEFAULT '',
  status        ENUM('published','draft') NOT NULL DEFAULT 'published',
  sort_order    INT NOT NULL DEFAULT 0,
  created_at    DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at    DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uq_destinations_slug (slug),
  KEY idx_destinations_order (status, sort_order)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Highlights + things to do (ordered lists)
DROP TABLE IF EXISTS destination_items;
CREATE TABLE destination_items (
  id             INT UNSIGNED NOT NULL AUTO_INCREMENT,
  destination_id INT UNSIGNED NOT NULL,
  type           ENUM('highlight','thing') NOT NULL,
  text           VARCHAR(300) NOT NULL,
  position       INT NOT NULL DEFAULT 0,
  PRIMARY KEY (id),
  KEY idx_dest_items (destination_id, type, position),
  CONSTRAINT fk_dest_items_dest FOREIGN KEY (destination_id) REFERENCES destinations (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

DROP TABLE IF EXISTS destination_gallery;
CREATE TABLE destination_gallery (
  id             INT UNSIGNED NOT NULL AUTO_INCREMENT,
  destination_id INT UNSIGNED NOT NULL,
  image          VARCHAR(255) NOT NULL,
  position       INT NOT NULL DEFAULT 0,
  PRIMARY KEY (id),
  KEY idx_dest_gallery (destination_id, position),
  CONSTRAINT fk_dest_gallery_dest FOREIGN KEY (destination_id) REFERENCES destinations (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ----------------------------------------------------------------------------
-- Tour packages
-- ----------------------------------------------------------------------------
DROP TABLE IF EXISTS packages;
CREATE TABLE packages (
  id          INT UNSIGNED NOT NULL AUTO_INCREMENT,
  slug        VARCHAR(120) NOT NULL,
  title       VARCHAR(160) NOT NULL,
  subtitle    VARCHAR(255) NOT NULL DEFAULT '',
  region      ENUM('kashmir','ladakh','jammu') NOT NULL,
  nights      TINYINT UNSIGNED NOT NULL,
  days        TINYINT UNSIGNED NOT NULL,
  price_from  INT UNSIGNED NOT NULL DEFAULT 0,          -- INR per person
  image       VARCHAR(255) NOT NULL DEFAULT '',
  featured    TINYINT(1) NOT NULL DEFAULT 0,
  status      ENUM('published','draft') NOT NULL DEFAULT 'draft',
  sort_order  INT NOT NULL DEFAULT 0,
  created_at  DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at  DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uq_packages_slug (slug),
  KEY idx_packages_list (status, sort_order),
  KEY idx_packages_region (region)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Trip categories (honeymoon, family, adventure, pilgrimage, snow, group)
DROP TABLE IF EXISTS package_categories;
CREATE TABLE package_categories (
  package_id INT UNSIGNED NOT NULL,
  category   ENUM('honeymoon','family','adventure','pilgrimage','snow','group') NOT NULL,
  position   INT NOT NULL DEFAULT 0,
  PRIMARY KEY (package_id, category),
  CONSTRAINT fk_pkg_cat_pkg FOREIGN KEY (package_id) REFERENCES packages (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Destinations covered, in visit order (by slug, so packages survive destination edits)
DROP TABLE IF EXISTS package_destinations;
CREATE TABLE package_destinations (
  package_id       INT UNSIGNED NOT NULL,
  destination_slug VARCHAR(80) NOT NULL,
  position         INT NOT NULL DEFAULT 0,
  PRIMARY KEY (package_id, destination_slug),
  KEY idx_pkg_dest_slug (destination_slug),
  CONSTRAINT fk_pkg_dest_pkg FOREIGN KEY (package_id) REFERENCES packages (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Highlights / inclusions / exclusions (ordered lists)
DROP TABLE IF EXISTS package_items;
CREATE TABLE package_items (
  id         INT UNSIGNED NOT NULL AUTO_INCREMENT,
  package_id INT UNSIGNED NOT NULL,
  type       ENUM('highlight','inclusion','exclusion') NOT NULL,
  text       VARCHAR(300) NOT NULL,
  position   INT NOT NULL DEFAULT 0,
  PRIMARY KEY (id),
  KEY idx_pkg_items (package_id, type, position),
  CONSTRAINT fk_pkg_items_pkg FOREIGN KEY (package_id) REFERENCES packages (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Day-by-day itinerary
DROP TABLE IF EXISTS package_itinerary;
CREATE TABLE package_itinerary (
  id          INT UNSIGNED NOT NULL AUTO_INCREMENT,
  package_id  INT UNSIGNED NOT NULL,
  day         TINYINT UNSIGNED NOT NULL,
  title       VARCHAR(200) NOT NULL,
  description TEXT NOT NULL,
  stay        VARCHAR(120) NULL,
  PRIMARY KEY (id),
  KEY idx_pkg_itin (package_id, day),
  CONSTRAINT fk_pkg_itin_pkg FOREIGN KEY (package_id) REFERENCES packages (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ----------------------------------------------------------------------------
-- Reviews & FAQs
-- ----------------------------------------------------------------------------
DROP TABLE IF EXISTS testimonials;
CREATE TABLE testimonials (
  id         INT UNSIGNED NOT NULL AUTO_INCREMENT,
  name       VARCHAR(120) NOT NULL,
  from_city  VARCHAR(120) NOT NULL DEFAULT '',
  trip       VARCHAR(160) NOT NULL DEFAULT '',
  quote      TEXT NOT NULL,
  rating     TINYINT UNSIGNED NOT NULL DEFAULT 5,
  status     ENUM('published','draft') NOT NULL DEFAULT 'published',
  sort_order INT NOT NULL DEFAULT 0,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY idx_testimonials (status, sort_order)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

DROP TABLE IF EXISTS faqs;
CREATE TABLE faqs (
  id         INT UNSIGNED NOT NULL AUTO_INCREMENT,
  question   VARCHAR(300) NOT NULL,
  answer     TEXT NOT NULL,
  status     ENUM('published','draft') NOT NULL DEFAULT 'published',
  sort_order INT NOT NULL DEFAULT 0,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY idx_faqs (status, sort_order)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ----------------------------------------------------------------------------
-- Enquiries (leads from the website form)
-- ----------------------------------------------------------------------------
DROP TABLE IF EXISTS enquiries;
CREATE TABLE enquiries (
  id             INT UNSIGNED NOT NULL AUTO_INCREMENT,
  customer_id    INT UNSIGNED NULL,
  name           VARCHAR(120) NOT NULL,
  phone          VARCHAR(30)  NOT NULL,
  email          VARCHAR(190) NULL,
  destination    VARCHAR(120) NULL,
  package        VARCHAR(160) NULL,
  travel_month   VARCHAR(40)  NULL,
  travel_date    DATE NULL,
  adults         TINYINT UNSIGNED NOT NULL DEFAULT 1,
  children       TINYINT UNSIGNED NOT NULL DEFAULT 0,
  hotel_category VARCHAR(40)  NULL,
  budget         INT UNSIGNED NULL,
  message        TEXT NULL,
  source         VARCHAR(40)  NOT NULL DEFAULT 'website',   -- website | planner | package
  status         ENUM('new','contacted','quoted','booked','closed') NOT NULL DEFAULT 'new',
  stage          VARCHAR(30)  NOT NULL DEFAULT 'new',        -- CRM pipeline stage (config/crm.php)
  priority       ENUM('low','normal','high') NOT NULL DEFAULT 'normal',
  assigned_to    INT UNSIGNED NULL,
  next_follow_up_at DATETIME NULL,
  notes          TEXT NULL,                                  -- internal admin notes
  lost_reason    VARCHAR(200) NULL,
  ip             VARCHAR(45)  NULL,
  user_agent     VARCHAR(255) NULL,
  created_at     DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at     DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY idx_enquiries_status (status, created_at),
  KEY idx_enquiries_created (created_at),
  KEY idx_enquiries_stage (stage, created_at),
  KEY idx_enquiries_followup (next_follow_up_at),
  KEY idx_enquiries_customer (customer_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ----------------------------------------------------------------------------
-- Site settings (key/value: phones, emails, addresses, social links …)
-- ----------------------------------------------------------------------------
DROP TABLE IF EXISTS settings;
CREATE TABLE settings (
  `key`      VARCHAR(80) NOT NULL,
  `value`    TEXT NOT NULL,
  updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`key`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ----------------------------------------------------------------------------
-- Uploaded media + activity log
-- ----------------------------------------------------------------------------
DROP TABLE IF EXISTS media;
CREATE TABLE media (
  id            INT UNSIGNED NOT NULL AUTO_INCREMENT,
  path          VARCHAR(255) NOT NULL,          -- e.g. /uploads/2026/11/abc123.webp
  original_name VARCHAR(255) NOT NULL DEFAULT '',
  mime          VARCHAR(60)  NOT NULL,
  size_bytes    INT UNSIGNED NOT NULL DEFAULT 0,
  width         SMALLINT UNSIGNED NOT NULL DEFAULT 0,
  height        SMALLINT UNSIGNED NOT NULL DEFAULT 0,
  uploaded_by   INT UNSIGNED NULL,
  created_at    DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uq_media_path (path)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

DROP TABLE IF EXISTS activity_log;
CREATE TABLE activity_log (
  id         BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  admin_id   INT UNSIGNED NULL,
  action     VARCHAR(40)  NOT NULL,   -- created | updated | deleted | login | …
  entity     VARCHAR(40)  NOT NULL,   -- package | destination | …
  entity_id  INT UNSIGNED NULL,
  summary    VARCHAR(255) NOT NULL DEFAULT '',
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY idx_activity_created (created_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ----------------------------------------------------------------------------
-- Travel suite: customers, CRM, quotations, bookings, payments, invoices,
-- vendors, vehicles, services, tasks, templates, sequences
-- ----------------------------------------------------------------------------
DROP TABLE IF EXISTS customers;
CREATE TABLE customers (
  id          INT UNSIGNED NOT NULL AUTO_INCREMENT,
  name        VARCHAR(120) NOT NULL,
  phone       VARCHAR(30)  NOT NULL,
  email       VARCHAR(190) NULL,
  city        VARCHAR(120) NULL,
  address     VARCHAR(255) NULL,
  date_of_birth DATE NULL,
  anniversary DATE NULL,
  source      VARCHAR(40)  NOT NULL DEFAULT 'website',   -- website | walk-in | referral | phone | instagram | other
  tags        VARCHAR(255) NULL,                         -- comma separated, e.g. "vip,repeat"
  notes       TEXT NULL,
  created_by  INT UNSIGNED NULL,
  created_at  DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at  DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uq_customers_phone (phone),
  KEY idx_customers_name (name)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Timeline on a lead/customer: notes, calls, WhatsApp, emails, stage changes
DROP TABLE IF EXISTS lead_activities;
CREATE TABLE lead_activities (
  id          BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  enquiry_id  INT UNSIGNED NULL,
  customer_id INT UNSIGNED NULL,
  admin_id    INT UNSIGNED NULL,
  type        ENUM('note','call','whatsapp','email','meeting','stage','system') NOT NULL DEFAULT 'note',
  body        TEXT NOT NULL,
  created_at  DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY idx_lead_act_enquiry (enquiry_id, created_at),
  KEY idx_lead_act_customer (customer_id, created_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Follow-ups / reminders (shown on dashboard + calendar)
DROP TABLE IF EXISTS tasks;
CREATE TABLE tasks (
  id           INT UNSIGNED NOT NULL AUTO_INCREMENT,
  title        VARCHAR(200) NOT NULL,
  notes        TEXT NULL,
  due_at       DATETIME NOT NULL,
  related_type ENUM('enquiry','customer','quotation','booking','none') NOT NULL DEFAULT 'none',
  related_id   INT UNSIGNED NULL,
  assigned_to  INT UNSIGNED NULL,
  done_at      DATETIME NULL,
  created_by   INT UNSIGNED NULL,
  created_at   DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at   DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY idx_tasks_due (done_at, due_at),
  KEY idx_tasks_related (related_type, related_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Quotations
DROP TABLE IF EXISTS quotations;
CREATE TABLE quotations (
  id            INT UNSIGNED NOT NULL AUTO_INCREMENT,
  number        VARCHAR(40)  NOT NULL,                 -- e.g. QT-2026-0001
  customer_id   INT UNSIGNED NOT NULL,
  enquiry_id    INT UNSIGNED NULL,
  package_id    INT UNSIGNED NULL,
  title         VARCHAR(200) NOT NULL,
  travel_start  DATE NULL,
  travel_end    DATE NULL,
  adults        TINYINT UNSIGNED NOT NULL DEFAULT 2,
  children      TINYINT UNSIGNED NOT NULL DEFAULT 0,
  hotel_category VARCHAR(40) NULL,
  subtotal      DECIMAL(12,2) NOT NULL DEFAULT 0,
  discount      DECIMAL(12,2) NOT NULL DEFAULT 0,
  tax_percent   DECIMAL(5,2)  NOT NULL DEFAULT 0,
  tax_amount    DECIMAL(12,2) NOT NULL DEFAULT 0,
  total         DECIMAL(12,2) NOT NULL DEFAULT 0,
  valid_until   DATE NULL,
  status        ENUM('draft','sent','accepted','rejected','expired') NOT NULL DEFAULT 'draft',
  inclusions    TEXT NULL,                             -- one per line
  exclusions    TEXT NULL,                             -- one per line
  terms         TEXT NULL,
  notes         TEXT NULL,                             -- internal
  public_token  CHAR(32) NOT NULL,                     -- share link /q/{token}
  sent_at       DATETIME NULL,
  created_by    INT UNSIGNED NULL,
  created_at    DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at    DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uq_quotations_number (number),
  UNIQUE KEY uq_quotations_token (public_token),
  KEY idx_quotations_customer (customer_id),
  KEY idx_quotations_status (status, created_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

DROP TABLE IF EXISTS quotation_items;
CREATE TABLE quotation_items (
  id           INT UNSIGNED NOT NULL AUTO_INCREMENT,
  quotation_id INT UNSIGNED NOT NULL,
  type         ENUM('package','hotel','transport','activity','flight','other') NOT NULL DEFAULT 'other',
  description  VARCHAR(300) NOT NULL,
  qty          DECIMAL(8,2)  NOT NULL DEFAULT 1,
  unit_price   DECIMAL(12,2) NOT NULL DEFAULT 0,
  amount       DECIMAL(12,2) NOT NULL DEFAULT 0,
  position     INT NOT NULL DEFAULT 0,
  PRIMARY KEY (id),
  KEY idx_quotation_items (quotation_id, position),
  CONSTRAINT fk_quotation_items FOREIGN KEY (quotation_id) REFERENCES quotations (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

DROP TABLE IF EXISTS quotation_days;
CREATE TABLE quotation_days (
  id           INT UNSIGNED NOT NULL AUTO_INCREMENT,
  quotation_id INT UNSIGNED NOT NULL,
  day          TINYINT UNSIGNED NOT NULL,
  title        VARCHAR(200) NOT NULL,
  description  TEXT NOT NULL,
  stay         VARCHAR(120) NULL,
  PRIMARY KEY (id),
  KEY idx_quotation_days (quotation_id, day),
  CONSTRAINT fk_quotation_days FOREIGN KEY (quotation_id) REFERENCES quotations (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Bookings
DROP TABLE IF EXISTS bookings;
CREATE TABLE bookings (
  id            INT UNSIGNED NOT NULL AUTO_INCREMENT,
  number        VARCHAR(40)  NOT NULL,                 -- e.g. BK-2026-0001
  customer_id   INT UNSIGNED NOT NULL,
  quotation_id  INT UNSIGNED NULL,
  enquiry_id    INT UNSIGNED NULL,
  package_id    INT UNSIGNED NULL,
  title         VARCHAR(200) NOT NULL,
  travel_start  DATE NOT NULL,
  travel_end    DATE NOT NULL,
  adults        TINYINT UNSIGNED NOT NULL DEFAULT 2,
  children      TINYINT UNSIGNED NOT NULL DEFAULT 0,
  pickup_point  VARCHAR(160) NULL,
  drop_point    VARCHAR(160) NULL,
  total_amount  DECIMAL(12,2) NOT NULL DEFAULT 0,      -- agreed selling price
  status        ENUM('pending','confirmed','ongoing','completed','cancelled') NOT NULL DEFAULT 'confirmed',
  special_requests TEXT NULL,
  notes         TEXT NULL,                             -- internal
  assigned_to   INT UNSIGNED NULL,
  created_by    INT UNSIGNED NULL,
  created_at    DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at    DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uq_bookings_number (number),
  KEY idx_bookings_dates (travel_start, travel_end),
  KEY idx_bookings_status (status),
  KEY idx_bookings_customer (customer_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

DROP TABLE IF EXISTS booking_travellers;
CREATE TABLE booking_travellers (
  id          INT UNSIGNED NOT NULL AUTO_INCREMENT,
  booking_id  INT UNSIGNED NOT NULL,
  name        VARCHAR(120) NOT NULL,
  age         TINYINT UNSIGNED NULL,
  gender      ENUM('male','female','other') NULL,
  phone       VARCHAR(30) NULL,
  id_proof    VARCHAR(80) NULL,                         -- e.g. "Aadhaar ••••1234" (store masked only)
  position    INT NOT NULL DEFAULT 0,
  PRIMARY KEY (id),
  KEY idx_booking_travellers (booking_id, position),
  CONSTRAINT fk_booking_travellers FOREIGN KEY (booking_id) REFERENCES bookings (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Money received from the customer
DROP TABLE IF EXISTS payments;
CREATE TABLE payments (
  id          INT UNSIGNED NOT NULL AUTO_INCREMENT,
  receipt_no  VARCHAR(40) NOT NULL,                     -- e.g. RC-2026-0001
  booking_id  INT UNSIGNED NOT NULL,
  amount      DECIMAL(12,2) NOT NULL,
  method      ENUM('cash','upi','bank','card','cheque','other') NOT NULL DEFAULT 'upi',
  reference   VARCHAR(120) NULL,                        -- UPI txn id / cheque no.
  paid_at     DATE NOT NULL,
  notes       VARCHAR(255) NULL,
  created_by  INT UNSIGNED NULL,
  created_at  DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uq_payments_receipt (receipt_no),
  KEY idx_payments_booking (booking_id),
  KEY idx_payments_date (paid_at),
  CONSTRAINT fk_payments_booking FOREIGN KEY (booking_id) REFERENCES bookings (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- GST invoices
DROP TABLE IF EXISTS invoices;
CREATE TABLE invoices (
  id           INT UNSIGNED NOT NULL AUTO_INCREMENT,
  number       VARCHAR(40) NOT NULL,                    -- e.g. INV-2026-0001
  booking_id   INT UNSIGNED NULL,
  customer_id  INT UNSIGNED NOT NULL,
  issue_date   DATE NOT NULL,
  due_date     DATE NULL,
  place_of_supply VARCHAR(80) NULL,
  subtotal     DECIMAL(12,2) NOT NULL DEFAULT 0,
  discount     DECIMAL(12,2) NOT NULL DEFAULT 0,
  tax_percent  DECIMAL(5,2)  NOT NULL DEFAULT 0,
  cgst         DECIMAL(12,2) NOT NULL DEFAULT 0,
  sgst         DECIMAL(12,2) NOT NULL DEFAULT 0,
  igst         DECIMAL(12,2) NOT NULL DEFAULT 0,
  total        DECIMAL(12,2) NOT NULL DEFAULT 0,
  status       ENUM('draft','issued','paid','void') NOT NULL DEFAULT 'issued',
  notes        TEXT NULL,
  created_by   INT UNSIGNED NULL,
  created_at   DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at   DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uq_invoices_number (number),
  KEY idx_invoices_customer (customer_id),
  KEY idx_invoices_date (issue_date)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

DROP TABLE IF EXISTS invoice_items;
CREATE TABLE invoice_items (
  id          INT UNSIGNED NOT NULL AUTO_INCREMENT,
  invoice_id  INT UNSIGNED NOT NULL,
  description VARCHAR(300) NOT NULL,
  hsn_sac     VARCHAR(20) NULL,                         -- 998555 tour operator services
  qty         DECIMAL(8,2)  NOT NULL DEFAULT 1,
  unit_price  DECIMAL(12,2) NOT NULL DEFAULT 0,
  amount      DECIMAL(12,2) NOT NULL DEFAULT 0,
  position    INT NOT NULL DEFAULT 0,
  PRIMARY KEY (id),
  KEY idx_invoice_items (invoice_id, position),
  CONSTRAINT fk_invoice_items FOREIGN KEY (invoice_id) REFERENCES invoices (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Suppliers: hotels, houseboats, transport, guides, activities
DROP TABLE IF EXISTS vendors;
CREATE TABLE vendors (
  id             INT UNSIGNED NOT NULL AUTO_INCREMENT,
  type           ENUM('hotel','houseboat','transport','guide','activity','other') NOT NULL DEFAULT 'hotel',
  name           VARCHAR(160) NOT NULL,
  contact_person VARCHAR(120) NULL,
  phone          VARCHAR(30)  NULL,
  email          VARCHAR(190) NULL,
  city           VARCHAR(120) NULL,
  address        VARCHAR(255) NULL,
  gstin          VARCHAR(20)  NULL,
  bank_details   VARCHAR(255) NULL,
  rating         TINYINT UNSIGNED NULL,
  notes          TEXT NULL,
  is_active      TINYINT(1) NOT NULL DEFAULT 1,
  created_at     DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at     DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY idx_vendors_type (type, is_active)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Own fleet + drivers
DROP TABLE IF EXISTS vehicles;
CREATE TABLE vehicles (
  id               INT UNSIGNED NOT NULL AUTO_INCREMENT,
  name             VARCHAR(120) NOT NULL,              -- e.g. "Tempo Traveller 1"
  type             ENUM('sedan','suv','tempo','bus','4x4','other') NOT NULL DEFAULT 'sedan',
  registration_no  VARCHAR(30) NULL,
  seats            TINYINT UNSIGNED NOT NULL DEFAULT 4,
  driver_name      VARCHAR(120) NULL,
  driver_phone     VARCHAR(30)  NULL,
  insurance_expiry DATE NULL,
  permit_expiry    DATE NULL,
  notes            TEXT NULL,
  is_active        TINYINT(1) NOT NULL DEFAULT 1,
  created_at       DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at       DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- What a booking consumes (hotel nights, cab days …) → cost vs selling price = profit
DROP TABLE IF EXISTS booking_services;
CREATE TABLE booking_services (
  id            INT UNSIGNED NOT NULL AUTO_INCREMENT,
  booking_id    INT UNSIGNED NOT NULL,
  service_type  ENUM('hotel','houseboat','transport','guide','activity','flight','other') NOT NULL DEFAULT 'hotel',
  vendor_id     INT UNSIGNED NULL,
  vehicle_id    INT UNSIGNED NULL,
  description   VARCHAR(300) NOT NULL,
  service_date  DATE NULL,
  nights        TINYINT UNSIGNED NULL,
  cost_price    DECIMAL(12,2) NOT NULL DEFAULT 0,       -- what we pay the supplier
  paid_to_vendor DECIMAL(12,2) NOT NULL DEFAULT 0,
  status        ENUM('pending','confirmed','cancelled') NOT NULL DEFAULT 'pending',
  confirmation_no VARCHAR(80) NULL,
  notes         VARCHAR(255) NULL,
  position      INT NOT NULL DEFAULT 0,
  PRIMARY KEY (id),
  KEY idx_booking_services (booking_id, position),
  KEY idx_booking_services_vendor (vendor_id),
  KEY idx_booking_services_vehicle (vehicle_id, service_date),
  CONSTRAINT fk_booking_services FOREIGN KEY (booking_id) REFERENCES bookings (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- WhatsApp / email message templates with {{placeholders}}
DROP TABLE IF EXISTS message_templates;
CREATE TABLE message_templates (
  id         INT UNSIGNED NOT NULL AUTO_INCREMENT,
  channel    ENUM('whatsapp','email') NOT NULL DEFAULT 'whatsapp',
  name       VARCHAR(120) NOT NULL,
  subject    VARCHAR(200) NULL,
  body       TEXT NOT NULL,
  is_active  TINYINT(1) NOT NULL DEFAULT 1,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Document number counters (QT/BK/INV/RC per year) — use App\Core\Sequence::next()
DROP TABLE IF EXISTS sequences;
CREATE TABLE sequences (
  name       VARCHAR(40) NOT NULL,                      -- e.g. "quotation:2026"
  last_no    INT UNSIGNED NOT NULL DEFAULT 0,
  PRIMARY KEY (name)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

INSERT INTO message_templates (channel, name, subject, body) VALUES
  ('whatsapp', 'Enquiry — first reply', NULL, 'Hi {{customer_name}}, thank you for contacting {{company_name}}! We received your enquiry for {{trip}}. Our travel expert will share the best options shortly. — {{company_phone}}'),
  ('whatsapp', 'Quotation shared', NULL, 'Hi {{customer_name}}, here is your trip quotation {{quotation_number}} for {{trip}} ({{amount}}): {{quotation_link}} — valid till {{valid_until}}. Reply here for any changes. — {{company_name}}'),
  ('whatsapp', 'Booking confirmed', NULL, 'Hi {{customer_name}}, your booking {{booking_number}} for {{trip}} from {{travel_start}} is CONFIRMED. Total {{amount}}, paid {{paid}}, balance {{balance}}. Have a wonderful trip! — {{company_name}}'),
  ('whatsapp', 'Payment received', NULL, 'Hi {{customer_name}}, we received {{payment_amount}} for booking {{booking_number}} (receipt {{receipt_no}}). Balance due: {{balance}}. Thank you! — {{company_name}}'),
  ('whatsapp', 'Trip reminder', NULL, 'Hi {{customer_name}}, your {{trip}} starts on {{travel_start}}. Your driver details will be shared one day before. Carry warm clothes and ID proof. — {{company_name}}'),
  ('email', 'Quotation email', 'Your trip quotation {{quotation_number}} — {{company_name}}', 'Dear {{customer_name}},\n\nThank you for choosing {{company_name}}. Please find your quotation for {{trip}} here: {{quotation_link}}\n\nTotal: {{amount}} (valid till {{valid_until}}).\n\nWarm regards,\n{{company_name}}\n{{company_phone}}');

SET FOREIGN_KEY_CHECKS = 1;

-- ======================= starting content (seed) ============================

-- ============================================================================
-- Seed data generated from the website's src/data/* by scripts/export-seed.mts
-- Generated: 2026-11-12T09:51:54.917Z
-- Import AFTER schema.sql. Safe to re-run on an empty database only.
-- ============================================================================

SET NAMES utf8mb4;
SET FOREIGN_KEY_CHECKS = 0;

-- Destinations
INSERT INTO destinations (`id`, `slug`, `name`, `display_name`, `region`, `tagline`, `description`, `lat`, `lng`, `altitude_m`, `best_time`, `distance_note`, `image`, `card_image`, `credit`, `status`, `sort_order`) VALUES
  (1, 'srinagar', 'Srinagar', 'SRINAGAR', 'kashmir', 'Houseboats, shikaras & Mughal gardens', 'The summer capital of Jammu & Kashmir, wrapped around the mirror-still waters of Dal and Nigeen lakes. Wake up on a carved cedar houseboat, drift through floating vegetable markets at dawn by shikara and walk the terraced Mughal gardens of Nishat and Shalimar with the Zabarwan range behind you.', 34.0837, 74.7973, 1585, 'March – October · Tulip season in April', 'Our home base · 15 min from Srinagar airport (SXR)', '/images/destinations/srinagar.jpg', '/images/destinations/srinagar-5.jpg', 'Unsplash', 'published', 10),
  (2, 'gulmarg', 'Gulmarg', 'GULMARG', 'kashmir', 'Meadow of flowers, kingdom of snow', 'A cup-shaped meadow at the foot of Apharwat peak — wildflowers in summer, waist-deep powder in winter. Ride one of the highest cable cars in the world, the Gulmarg Gondola, then sledge, ski or simply sit with a kahwa and watch the snow peaks turn gold.', 34.0484, 74.3805, 2650, 'December – March for snow · May – September for meadows', '≈ 50 km · 1.5 – 2 hrs from Srinagar', '/images/destinations/gulmarg.jpg', NULL, 'Unsplash', 'published', 20),
  (3, 'pahalgam', 'Pahalgam', 'PAHALGAM', 'kashmir', 'Valley of shepherds on the Lidder river', 'Pine forests, rushing glacial water and wide green valleys made famous by Bollywood. Pahalgam is the gateway to Betaab, Aru and Chandanwari, and the base for the Amarnath Yatra — the perfect place to slow down for a couple of nights.', 34.0161, 75.315, 2740, 'April – October', '≈ 95 km · 2.5 – 3 hrs from Srinagar', '/images/destinations/pahalgam.jpg', NULL, 'Unsplash', 'published', 30),
  (4, 'sonamarg', 'Sonamarg', 'SONAMARG', 'kashmir', 'Meadow of gold below the glaciers', 'The last great meadow before the Zojila pass to Ladakh. Sonamarg sits beneath the Thajiwas glacier, with the Sindh river cutting through the valley — snow you can touch even in June.', 34.3036, 75.293, 2800, 'April – October', '≈ 80 km · 2.5 – 3 hrs from Srinagar', '/images/destinations/sonamarg.jpg', NULL, 'Unsplash', 'published', 40),
  (5, 'ladakh', 'Ladakh', 'LADAKH', 'ladakh', 'Land of high passes', 'A high-altitude desert of moonscapes, monasteries and impossibly blue lakes. From Leh, cross Khardung La to the sand dunes and double-humped camels of Nubra, then drive to Pangong Tso, the 134 km lake that changes colour with the sky.', 34.1526, 77.5771, 3500, 'May – September', '≈ 420 km from Srinagar by road · or 1 hr flight to Leh', '/images/destinations/ladakh.jpg', NULL, 'Unsplash', 'published', 50),
  (6, 'katra', 'Katra', 'KATRA', 'jammu', 'Gateway to Mata Vaishno Devi', 'The base town for the sacred Mata Vaishno Devi shrine in the Trikuta hills. Pilgrims walk the 12 km path to the Bhawan — or take a pony, palki or helicopter — and the whole mountain glows with lights through the night.', 32.9916, 74.9319, 754, 'March – October · Navratri is the most auspicious', '≈ 50 km · 1.5 hrs from Jammu', '/images/destinations/katra.jpg', NULL, 'Unsplash', 'published', 60),
  (7, 'jammu', 'Jammu', 'JAMMU', 'jammu', 'City of temples on the Tawi', 'The winter capital, perched on the banks of the Tawi river. Explore the Raghunath temple complex, Bahu Fort above the river and the Dogra palaces of Mubarak Mandi — then escape to the pine-scented heights of Patnitop.', 32.7266, 74.857, 327, 'October – March', 'Railhead & airport (IXJ) · ≈ 260 km to Srinagar', '/images/destinations/jammu.jpg', NULL, 'Unsplash', 'published', 70);

INSERT INTO destination_items (`destination_id`, `type`, `text`, `position`) VALUES
  (1, 'highlight', 'Dal Lake', 0),
  (1, 'highlight', 'Houseboat stay', 1),
  (1, 'highlight', 'Nishat & Shalimar Bagh', 2),
  (1, 'highlight', 'Tulip Garden', 3),
  (1, 'highlight', 'Old City & Jamia Masjid', 4),
  (1, 'thing', 'Sunrise shikara ride to the floating market', 0),
  (1, 'thing', 'Overnight on a heritage houseboat', 1),
  (1, 'thing', 'Walk the Mughal gardens — Nishat, Shalimar, Chashme Shahi', 2),
  (1, 'thing', 'Shop for Pashmina, papier-mâché and saffron', 3),
  (1, 'thing', 'Taste a traditional Wazwan feast', 4),
  (2, 'highlight', 'Gulmarg Gondola', 0),
  (2, 'highlight', 'Apharwat Peak', 1),
  (2, 'highlight', 'Skiing & sledging', 2),
  (2, 'highlight', 'St. Mary\'s Church', 3),
  (2, 'highlight', 'Strawberry valley', 4),
  (2, 'thing', 'Gondola phase 1 & 2 up to Apharwat', 0),
  (2, 'thing', 'Ski lessons with certified instructors', 1),
  (2, 'thing', 'Sledge and snow-bike rides', 2),
  (2, 'thing', 'Pony ride to Khilanmarg', 3),
  (2, 'thing', 'Golf at one of the highest greens in the world', 4),
  (3, 'highlight', 'Betaab Valley', 0),
  (3, 'highlight', 'Aru Valley', 1),
  (3, 'highlight', 'Chandanwari', 2),
  (3, 'highlight', 'Lidder river', 3),
  (3, 'highlight', 'Pine-forest walks', 4),
  (3, 'thing', 'Explore Aru Valley\'s meadows and pony trails', 0),
  (3, 'thing', 'Picnic in Betaab Valley', 1),
  (3, 'thing', 'Trout fishing on the Lidder', 2),
  (3, 'thing', 'River rafting (seasonal)', 3),
  (3, 'thing', 'Riverside camping and bonfire', 4),
  (4, 'highlight', 'Thajiwas Glacier', 0),
  (4, 'highlight', 'Zero Point, Zojila', 1),
  (4, 'highlight', 'Sindh river', 2),
  (4, 'highlight', 'Vishansar trek base', 3),
  (4, 'thing', 'Pony or sledge ride to Thajiwas glacier', 0),
  (4, 'thing', 'Snow point at Zero Point (seasonal)', 1),
  (4, 'thing', 'River rafting on the Sindh', 2),
  (4, 'thing', 'Day hikes towards the Great Lakes', 3),
  (5, 'highlight', 'Pangong Tso', 0),
  (5, 'highlight', 'Nubra Valley', 1),
  (5, 'highlight', 'Khardung La', 2),
  (5, 'highlight', 'Thiksey & Hemis monasteries', 3),
  (5, 'highlight', 'Indus–Zanskar Sangam', 4),
  (5, 'thing', 'Overnight camp beside Pangong lake', 0),
  (5, 'thing', 'Bactrian camel ride at Hunder dunes', 1),
  (5, 'thing', 'Cross Khardung La, one of the highest motorable passes', 2),
  (5, 'thing', 'Morning prayers at Thiksey monastery', 3),
  (5, 'thing', 'Rafting at the Indus–Zanskar confluence', 4),
  (6, 'highlight', 'Mata Vaishno Devi Bhawan', 0),
  (6, 'highlight', 'Bhairon Temple', 1),
  (6, 'highlight', 'Ardhkuwari', 2),
  (6, 'highlight', 'Helicopter darshan', 3),
  (6, 'thing', 'Trek to the Bhawan via the new Tarakote route', 0),
  (6, 'thing', 'Helicopter booking assistance from Katra to Sanjichhat', 1),
  (6, 'thing', 'Ropeway to Bhairon Baba temple', 2),
  (6, 'thing', 'Evening aarti darshan', 3),
  (7, 'highlight', 'Raghunath Temple', 0),
  (7, 'highlight', 'Bahu Fort', 1),
  (7, 'highlight', 'Mubarak Mandi Palace', 2),
  (7, 'highlight', 'Amar Mahal', 3),
  (7, 'highlight', 'Patnitop day trip', 4),
  (7, 'thing', 'Darshan at Raghunath and Ranbireshwar temples', 0),
  (7, 'thing', 'Sunset at Bahu Fort and Bagh-e-Bahu', 1),
  (7, 'thing', 'Day trip to Patnitop and Sanasar', 2),
  (7, 'thing', 'Try Kalari cheese and Rajma-Chawal', 3);

INSERT INTO destination_gallery (`destination_id`, `image`, `position`) VALUES
  (1, '/images/destinations/srinagar-2.jpg', 0),
  (1, '/images/destinations/srinagar-3.jpg', 1),
  (1, '/images/destinations/srinagar-4.jpg', 2),
  (1, '/images/destinations/srinagar-5.jpg', 3),
  (2, '/images/destinations/gulmarg-2.jpg', 0),
  (2, '/images/destinations/gulmarg-3.jpg', 1),
  (2, '/images/destinations/gulmarg-4.jpg', 2),
  (3, '/images/destinations/pahalgam-2.jpg', 0),
  (3, '/images/destinations/pahalgam-3.jpg', 1),
  (3, '/images/destinations/pahalgam-4.jpg', 2),
  (4, '/images/destinations/sonamarg-2.jpg', 0),
  (4, '/images/destinations/sonamarg-3.jpg', 1),
  (4, '/images/destinations/sonamarg-4.jpg', 2),
  (5, '/images/destinations/ladakh-2.jpg', 0),
  (5, '/images/destinations/ladakh-3.jpg', 1),
  (5, '/images/destinations/ladakh-4.jpg', 2),
  (5, '/images/destinations/ladakh-5.jpg', 3),
  (5, '/images/destinations/ladakh-6.jpg', 4),
  (5, '/images/destinations/ladakh-7.jpg', 5),
  (6, '/images/destinations/katra-2.jpg', 0),
  (6, '/images/destinations/katra-3.jpg', 1),
  (6, '/images/destinations/katra-4.jpg', 2),
  (7, '/images/destinations/jammu-2.jpg', 0),
  (7, '/images/destinations/jammu-3.jpg', 1);

-- Packages (PRICES ARE PLACEHOLDERS — edit them in the admin panel)
INSERT INTO packages (`id`, `slug`, `title`, `subtitle`, `region`, `nights`, `days`, `price_from`, `image`, `featured`, `status`, `sort_order`) VALUES
  (1, 'kashmir-paradise', 'Kashmir Paradise', 'Srinagar, Sonamarg, Gulmarg & Pahalgam in one easy loop', 'kashmir', 5, 6, 15999, '/images/destinations/pahalgam-2.jpg', 1, 'published', 10),
  (2, 'kashmir-honeymoon', 'Kashmir Honeymoon', 'A houseboat night, a candle-light shikara and slow days in the mountains', 'kashmir', 6, 7, 21999, '/images/destinations/srinagar-3.jpg', 1, 'published', 20),
  (3, 'kashmir-winter-snow', 'Kashmir Winter Snow', 'Gulmarg in deep snow — gondola, skiing and snow play (Dec – Feb)', 'kashmir', 4, 5, 13999, '/images/destinations/gulmarg-3.jpg', 0, 'published', 30),
  (4, 'ladakh-high-passes', 'Ladakh High Passes', 'Leh, Nubra via Khardung La and Pangong Lake — with a proper acclimatisation day', 'ladakh', 6, 7, 24999, '/images/destinations/ladakh-3.jpg', 1, 'published', 40),
  (5, 'srinagar-leh-road-trip', 'Srinagar to Leh Road Trip', 'Over Zojila to Kargil, Leh, Nubra and Pangong — the classic Himalayan drive', 'ladakh', 9, 10, 34999, '/images/destinations/ladakh-5.jpg', 0, 'published', 50),
  (6, 'vaishno-devi-yatra', 'Vaishno Devi Yatra', 'Jammu – Katra – Bhawan – Bhairon, with comfortable stays in Katra', 'jammu', 2, 3, 6999, '/images/destinations/katra-3.jpg', 1, 'published', 60),
  (7, 'jammu-katra-kashmir', 'Jammu, Katra & Kashmir', 'Mata Vaishno Devi darshan, Patnitop, then the valleys of Kashmir', 'kashmir', 8, 9, 27999, '/images/destinations/srinagar-5.jpg', 0, 'published', 70),
  (8, 'jammu-heritage-patnitop', 'Jammu Heritage & Patnitop', 'The City of Temples, Dogra palaces and the meadows of Patnitop & Sanasar', 'jammu', 3, 4, 9999, '/images/destinations/jammu-2.jpg', 0, 'published', 80);

INSERT INTO package_categories (`package_id`, `category`, `position`) VALUES
  (1, 'family', 0),
  (1, 'honeymoon', 1),
  (2, 'honeymoon', 0),
  (3, 'snow', 0),
  (3, 'adventure', 1),
  (4, 'adventure', 0),
  (4, 'group', 1),
  (5, 'adventure', 0),
  (6, 'pilgrimage', 0),
  (6, 'family', 1),
  (7, 'family', 0),
  (7, 'pilgrimage', 1),
  (8, 'family', 0),
  (8, 'group', 1);

INSERT INTO package_destinations (`package_id`, `destination_slug`, `position`) VALUES
  (1, 'srinagar', 0),
  (1, 'sonamarg', 1),
  (1, 'gulmarg', 2),
  (1, 'pahalgam', 3),
  (2, 'srinagar', 0),
  (2, 'gulmarg', 1),
  (2, 'pahalgam', 2),
  (3, 'srinagar', 0),
  (3, 'gulmarg', 1),
  (4, 'ladakh', 0),
  (5, 'srinagar', 0),
  (5, 'sonamarg', 1),
  (5, 'ladakh', 2),
  (6, 'jammu', 0),
  (6, 'katra', 1),
  (7, 'jammu', 0),
  (7, 'katra', 1),
  (7, 'srinagar', 2),
  (7, 'gulmarg', 3),
  (7, 'pahalgam', 4),
  (8, 'jammu', 0);

INSERT INTO package_items (`package_id`, `type`, `text`, `position`) VALUES
  (1, 'highlight', 'Shikara ride on Dal Lake at sunset', 0),
  (1, 'highlight', 'Thajiwas Glacier views at Sonamarg', 1),
  (1, 'highlight', 'Gulmarg Gondola to Kongdoori (tickets extra)', 2),
  (1, 'highlight', 'Betaab Valley, Aru Valley & the Lidder river at Pahalgam', 3),
  (1, 'highlight', 'Saffron fields of Pampore and the Awantipora temple ruins', 4),
  (1, 'highlight', 'Mughal Gardens — Nishat, Shalimar & Chashme Shahi', 5),
  (1, 'inclusion', '5 nights\' accommodation on twin sharing (houseboat / hotel as per itinerary)', 0),
  (1, 'inclusion', 'Daily breakfast & dinner', 1),
  (1, 'inclusion', 'Private cab with driver for the entire trip', 2),
  (1, 'inclusion', 'Srinagar airport pick-up and drop', 3),
  (1, 'inclusion', 'Sightseeing as per itinerary', 4),
  (1, 'inclusion', '1-hour shikara ride on Dal Lake', 5),
  (1, 'inclusion', 'Driver allowances, fuel, tolls & parking', 6),
  (1, 'exclusion', 'Airfare / train tickets', 0),
  (1, 'exclusion', 'Gulmarg Gondola tickets', 1),
  (1, 'exclusion', 'Pony rides and local union cabs at Sonamarg, Gulmarg & Pahalgam', 2),
  (1, 'exclusion', 'Garden and monument entry fees', 3),
  (1, 'exclusion', 'Lunch, personal expenses, tips and anything not listed in inclusions', 4),
  (1, 'exclusion', 'Travel insurance', 5),
  (1, 'exclusion', 'GST, if applicable', 6),
  (2, 'highlight', 'One night on a traditional Dal Lake houseboat', 0),
  (2, 'highlight', 'Candle-light shikara ride on your last evening', 1),
  (2, 'highlight', 'Overnight stays in Gulmarg and Pahalgam — not rushed day trips', 2),
  (2, 'highlight', 'Gulmarg Gondola to Kongdoori & Apharwat (tickets extra)', 3),
  (2, 'highlight', 'Aru Valley, Betaab Valley & Chandanwari', 4),
  (2, 'highlight', 'Mughal Gardens and Pari Mahal above Dal Lake', 5),
  (2, 'inclusion', '6 nights\' accommodation on twin sharing (1 night houseboat, 5 nights hotel)', 0),
  (2, 'inclusion', 'Daily breakfast & dinner', 1),
  (2, 'inclusion', 'Private cab with driver for the entire trip', 2),
  (2, 'inclusion', 'Srinagar airport pick-up and drop', 3),
  (2, 'inclusion', 'Sightseeing as per itinerary', 4),
  (2, 'inclusion', 'Sunset shikara ride and a candle-light shikara ride on Dal Lake', 5),
  (2, 'inclusion', 'Driver allowances, fuel, tolls & parking', 6),
  (2, 'exclusion', 'Airfare / train tickets', 0),
  (2, 'exclusion', 'Gulmarg Gondola tickets', 1),
  (2, 'exclusion', 'Pony rides and local union cabs at Gulmarg & Pahalgam', 2),
  (2, 'exclusion', 'Garden and monument entry fees', 3),
  (2, 'exclusion', 'Lunch, personal expenses and tips', 4),
  (2, 'exclusion', 'Travel insurance', 5),
  (2, 'exclusion', 'GST, if applicable', 6),
  (3, 'highlight', 'Two nights in snow-covered Gulmarg', 0),
  (3, 'highlight', 'Gulmarg Gondola up to Apharwat, weather permitting (tickets extra)', 1),
  (3, 'highlight', 'Beginner ski lessons or sledging on the slopes', 2),
  (3, 'highlight', 'Kahwa by the fire and Kashmiri wazwan in Srinagar', 3),
  (3, 'highlight', 'Winter views of Dal Lake and the Zabarwan range', 4),
  (3, 'inclusion', '4 nights\' accommodation on twin sharing with room heating', 0),
  (3, 'inclusion', 'Daily breakfast & dinner', 1),
  (3, 'inclusion', 'Private cab with driver (snow chains fitted when required)', 2),
  (3, 'inclusion', 'Srinagar airport pick-up and drop', 3),
  (3, 'inclusion', 'Sightseeing as per itinerary', 4),
  (3, 'inclusion', 'Driver allowances, fuel, tolls & parking', 5),
  (3, 'exclusion', 'Airfare / train tickets', 0),
  (3, 'exclusion', 'Gulmarg Gondola tickets', 1),
  (3, 'exclusion', 'Ski equipment hire, ski instructors and sledges', 2),
  (3, 'exclusion', 'Snow boots / jackets on hire', 3),
  (3, 'exclusion', 'Local union cabs at Gulmarg where applicable', 4),
  (3, 'exclusion', 'Personal expenses and travel insurance', 5),
  (3, 'exclusion', 'GST, if applicable', 6),
  (4, 'highlight', 'Full rest day on arrival to acclimatise at 3,500 m', 0),
  (4, 'highlight', 'Khardung La (≈ 5,350 m) on the way to Nubra Valley', 1),
  (4, 'highlight', 'Hunder sand dunes and Diskit Monastery', 2),
  (4, 'highlight', 'Pangong Tso via the Shyok river route', 3),
  (4, 'highlight', 'Chang La pass, Thiksey Monastery and Shey Palace', 4),
  (4, 'highlight', 'Shanti Stupa, Leh Palace and Magnetic Hill', 5),
  (4, 'inclusion', '6 nights\' accommodation on twin sharing (hotels in Leh, camps / guesthouses at Nubra & Pangong)', 0),
  (4, 'inclusion', 'Daily breakfast & dinner', 1),
  (4, 'inclusion', 'Private SUV with an experienced Ladakh driver', 2),
  (4, 'inclusion', 'Leh airport pick-up and drop', 3),
  (4, 'inclusion', 'Inner Line / protected area permits arranged for Nubra & Pangong (government fees as applicable)', 4),
  (4, 'inclusion', 'Sightseeing as per itinerary', 5),
  (4, 'inclusion', 'Driver allowances, fuel, tolls & parking', 6),
  (4, 'exclusion', 'Airfare to / from Leh', 0),
  (4, 'exclusion', 'Camel safari at Hunder and monastery entry fees', 1),
  (4, 'exclusion', 'Oxygen cylinders and medical expenses', 2),
  (4, 'exclusion', 'Lunch, personal expenses and tips', 3),
  (4, 'exclusion', 'Travel insurance (strongly recommended for high altitude)', 4),
  (4, 'exclusion', 'GST, if applicable', 5),
  (5, 'highlight', 'Zojila pass (≈ 3,530 m) from Sonamarg into Ladakh', 0),
  (5, 'highlight', 'Kargil War Memorial at Drass', 1),
  (5, 'highlight', 'Mulbekh Maitreya, Namika La, Fotu La and Lamayuru \'moonland\'', 2),
  (5, 'highlight', 'Khardung La to Nubra Valley and the Hunder dunes', 3),
  (5, 'highlight', 'Pangong Tso via the Shyok route, return over Chang La', 4),
  (5, 'highlight', 'Gradual gain in altitude — kinder on the body than flying in', 5),
  (5, 'inclusion', '9 nights\' accommodation on twin sharing (hotels, camps / guesthouses at Nubra & Pangong)', 0),
  (5, 'inclusion', 'Daily breakfast & dinner', 1),
  (5, 'inclusion', 'Private SUV with an experienced mountain driver for the full route', 2),
  (5, 'inclusion', 'Srinagar airport pick-up and Leh airport drop', 3),
  (5, 'inclusion', 'Inner Line / protected area permits arranged for Nubra & Pangong (government fees as applicable)', 4),
  (5, 'inclusion', 'Shikara ride on Dal Lake', 5),
  (5, 'inclusion', 'Driver allowances, fuel, tolls & parking', 6),
  (5, 'exclusion', 'Airfare (into Srinagar and out of Leh)', 0),
  (5, 'exclusion', 'Pony rides and local union cabs at Sonamarg', 1),
  (5, 'exclusion', 'Camel safari, monastery and museum entry fees', 2),
  (5, 'exclusion', 'Oxygen cylinders and medical expenses', 3),
  (5, 'exclusion', 'Lunch, personal expenses and tips', 4),
  (5, 'exclusion', 'Travel insurance', 5),
  (5, 'exclusion', 'GST, if applicable', 6),
  (6, 'highlight', 'Darshan at the holy cave shrine of Mata Vaishno Devi', 0),
  (6, 'highlight', 'Bhairon temple visit to complete the yatra', 1),
  (6, 'highlight', 'Help with yatra registration (RFID card) at Katra', 2),
  (6, 'highlight', 'Walk, pony, palki, battery car or helicopter — your choice', 3),
  (6, 'highlight', 'Raghunath Temple in Jammu on the way back', 4),
  (6, 'inclusion', '2 nights\' accommodation in Katra on twin sharing', 0),
  (6, 'inclusion', 'Daily breakfast & dinner', 1),
  (6, 'inclusion', 'Private cab with driver for Jammu – Katra – Jammu', 2),
  (6, 'inclusion', 'Jammu railway station / airport pick-up and drop', 3),
  (6, 'inclusion', 'Assistance with yatra registration and route guidance', 4),
  (6, 'inclusion', 'Driver allowances, fuel, tolls & parking', 5),
  (6, 'exclusion', 'Train / airfare to Jammu', 0),
  (6, 'exclusion', 'Helicopter, pony, palki, battery car and ropeway tickets', 1),
  (6, 'exclusion', 'Offerings, prasad and donations at the shrine', 2),
  (6, 'exclusion', 'Lunch, personal expenses and porters', 3),
  (6, 'exclusion', 'Travel insurance', 4),
  (6, 'exclusion', 'GST, if applicable', 5),
  (7, 'highlight', 'Vaishno Devi darshan with two nights in Katra', 0),
  (7, 'highlight', 'A night in the pine forests of Patnitop', 1),
  (7, 'highlight', 'Scenic Jammu–Srinagar highway through the Banihal tunnel', 2),
  (7, 'highlight', 'Dal Lake shikara ride and the Mughal Gardens', 3),
  (7, 'highlight', 'Gulmarg Gondola day (tickets extra)', 4),
  (7, 'highlight', 'Two nights in Pahalgam by the Lidder river', 5),
  (7, 'inclusion', '8 nights\' accommodation on twin sharing (houseboat / hotel as per itinerary)', 0),
  (7, 'inclusion', 'Daily breakfast & dinner', 1),
  (7, 'inclusion', 'Private cab with driver for the entire trip', 2),
  (7, 'inclusion', 'Jammu railway station / airport pick-up and Srinagar airport drop', 3),
  (7, 'inclusion', 'Sightseeing as per itinerary', 4),
  (7, 'inclusion', '1-hour shikara ride on Dal Lake', 5),
  (7, 'inclusion', 'Assistance with Vaishno Devi yatra registration', 6),
  (7, 'inclusion', 'Driver allowances, fuel, tolls & parking', 7),
  (7, 'exclusion', 'Train / airfare', 0),
  (7, 'exclusion', 'Helicopter, pony, palki, battery car and ropeway tickets at Vaishno Devi', 1),
  (7, 'exclusion', 'Gulmarg Gondola tickets', 2),
  (7, 'exclusion', 'Pony rides and local union cabs at Gulmarg & Pahalgam', 3),
  (7, 'exclusion', 'Garden and monument entry fees', 4),
  (7, 'exclusion', 'Lunch, personal expenses and travel insurance', 5),
  (7, 'exclusion', 'GST, if applicable', 6),
  (8, 'highlight', 'Raghunath Temple and Ranbireshwar Temple', 0),
  (8, 'highlight', 'Bahu Fort, Bawe Wali Mata temple and Bagh-e-Bahu', 1),
  (8, 'highlight', 'Mubarak Mandi palace complex and Amar Mahal Palace', 2),
  (8, 'highlight', 'Deodar forests and viewpoints of Patnitop', 3),
  (8, 'highlight', 'Sanasar meadows — paragliding in season', 4),
  (8, 'inclusion', '3 nights\' accommodation on twin sharing (1 Jammu, 2 Patnitop)', 0),
  (8, 'inclusion', 'Daily breakfast & dinner', 1),
  (8, 'inclusion', 'Private cab with driver for the entire trip', 2),
  (8, 'inclusion', 'Jammu railway station / airport pick-up and drop', 3),
  (8, 'inclusion', 'Sightseeing as per itinerary', 4),
  (8, 'inclusion', 'Driver allowances, fuel, tolls & parking', 5),
  (8, 'exclusion', 'Train / airfare to Jammu', 0),
  (8, 'exclusion', 'Museum and monument entry fees', 1),
  (8, 'exclusion', 'Paragliding, horse rides and other activities', 2),
  (8, 'exclusion', 'Lunch and personal expenses', 3),
  (8, 'exclusion', 'Travel insurance', 4),
  (8, 'exclusion', 'GST, if applicable', 5);

INSERT INTO package_itinerary (`package_id`, `day`, `title`, `description`, `stay`) VALUES
  (1, 1, 'Arrive Srinagar · Dal Lake shikara', 'Pick-up from Srinagar airport and transfer to your houseboat or hotel. In the evening, glide across Dal Lake on a shikara past floating gardens and the lake market. Dinner and overnight in Srinagar.', 'Srinagar'),
  (1, 2, 'Day trip to Sonamarg', 'Drive about 80 km along the Sindh river to Sonamarg, the \'Meadow of Gold\'. Hire a pony or walk towards Thajiwas Glacier, then return to Srinagar by evening.', 'Srinagar'),
  (1, 3, 'Srinagar → Gulmarg', 'A 1.5–2 hour drive through Tangmarg brings you to Gulmarg. Ride the Gulmarg Gondola to Kongdoori (Phase 1) or on to Apharwat (Phase 2, weather permitting), and stroll past St. Mary\'s Church and the golf course.', 'Gulmarg'),
  (1, 4, 'Gulmarg → Pahalgam', 'Drive to Pahalgam (around 4–5 hours), stopping at the saffron fields of Pampore and the 9th-century Awantipora temple ruins. Evening walk along the Lidder river.', 'Pahalgam'),
  (1, 5, 'Pahalgam valleys → Srinagar', 'Morning visit to Betaab Valley, Aru Valley or Chandanwari by local union cab. Drive back to Srinagar and visit the Mughal Gardens — Nishat, Shalimar and Chashme Shahi — if time allows.', 'Srinagar'),
  (1, 6, 'Departure', 'After breakfast, a little time for shopping for pashmina, dry fruits or saffron before your drop at Srinagar airport.', NULL),
  (2, 1, 'Arrive Srinagar · Houseboat night', 'Airport pick-up and transfer to your houseboat on Dal Lake. Spend the evening on a sunset shikara ride as the lake lights up. Dinner and overnight on the houseboat.', 'Houseboat, Dal Lake'),
  (2, 2, 'Srinagar sightseeing', 'Visit Nishat Bagh, Shalimar Bagh and Chashme Shahi, then Pari Mahal for sweeping views over Dal Lake. Check in to your hotel in Srinagar for the night.', 'Srinagar'),
  (2, 3, 'Srinagar → Gulmarg', 'Drive to Gulmarg (around 50 km). Take the Gulmarg Gondola to Kongdoori, and on to Apharwat if the weather allows. Quiet evening in the meadow town.', 'Gulmarg'),
  (2, 4, 'Gulmarg → Pahalgam', 'A scenic drive to Pahalgam via the saffron town of Pampore and the Awantipora ruins. Settle in by the Lidder river and enjoy the evening at leisure.', 'Pahalgam'),
  (2, 5, 'Pahalgam valleys', 'Explore Aru Valley, Betaab Valley and Chandanwari by local union cab, or simply walk the riverside trails. A slow day to enjoy the pine forests together.', 'Pahalgam'),
  (2, 6, 'Pahalgam → Srinagar · Candle-light shikara', 'Return to Srinagar after breakfast with time for shopping in the old city. As evening falls, a candle-light shikara ride on Dal Lake rounds off the trip.', 'Srinagar'),
  (2, 7, 'Departure', 'Breakfast and drop at Srinagar airport with memories to last a lifetime.', NULL),
  (3, 1, 'Arrive Srinagar', 'Pick-up from Srinagar airport and check in. If the weather is kind, take a short shikara ride on Dal Lake; otherwise warm up with kahwa. Overnight in Srinagar.', 'Srinagar'),
  (3, 2, 'Srinagar → Gulmarg', 'Drive to Gulmarg through snowy Tangmarg (snow chains may be needed on the final stretch). Afternoon of snow play, sledging or a first look at the ski slopes.', 'Gulmarg'),
  (3, 3, 'Gondola & ski day', 'Ride the Gulmarg Gondola to Kongdoori and on to Apharwat when Phase 2 is operating. Book a beginner ski lesson with a certified local instructor or simply enjoy the views.', 'Gulmarg'),
  (3, 4, 'Gulmarg → Srinagar', 'Return to Srinagar. Visit Shankaracharya Temple or Pari Mahal for winter views, and the old-city markets for pashmina and walnut-wood crafts.', 'Srinagar'),
  (3, 5, 'Departure', 'Breakfast and drop at Srinagar airport. Winter flights can be affected by weather, so we keep in touch until you are checked in.', NULL),
  (4, 1, 'Arrive Leh · Rest & acclimatise', 'Pick-up from Leh airport (IXL) and transfer to your hotel. Rest completely today — drink plenty of water, avoid exertion and let your body adjust to 3,500 m. Short evening stroll in Leh market only if you feel well.', 'Leh'),
  (4, 2, 'Leh local sightseeing', 'An easy day: Shanti Stupa, Leh Palace, the Hall of Fame museum, Gurudwara Pathar Sahib, Magnetic Hill and the Indus–Zanskar confluence at Sangam.', 'Leh'),
  (4, 3, 'Leh → Khardung La → Nubra Valley', 'Drive about 120 km over Khardung La (≈ 5,350 m) into Nubra Valley. Visit Diskit Monastery and its giant Maitreya Buddha, then the Hunder sand dunes where double-humped Bactrian camels graze.', 'Nubra Valley'),
  (4, 4, 'Nubra → Pangong Lake via Shyok', 'Follow the Shyok river on the direct route to Pangong Tso (around 6–7 hours, road conditions permitting). Evening by the lake as its colours shift from turquoise to deep blue.', 'Pangong'),
  (4, 5, 'Pangong → Chang La → Leh', 'Sunrise at Pangong, then drive back to Leh over Chang La. Stop at Thiksey Monastery and Shey Palace on the way.', 'Leh'),
  (4, 6, 'Hemis Monastery · Leisure', 'Visit Hemis Monastery, the largest in Ladakh, then spend the afternoon at leisure in Leh for cafés and shopping.', 'Leh'),
  (4, 7, 'Departure', 'Early-morning drop at Leh airport for your onward flight.', NULL),
  (5, 1, 'Arrive Srinagar', 'Airport pick-up and check in. Evening shikara ride on Dal Lake and an early night before the road journey.', 'Srinagar'),
  (5, 2, 'Srinagar → Sonamarg', 'A short 80 km drive along the Sindh river to Sonamarg (≈ 2,800 m) — a gentle first step up in altitude. Afternoon walk or pony ride towards Thajiwas Glacier.', 'Sonamarg'),
  (5, 3, 'Sonamarg → Zojila → Drass → Kargil', 'Cross Zojila pass into Ladakh and stop at the Kargil War Memorial in Drass, one of the coldest inhabited places in India. Continue to Kargil on the Suru river (about 125 km in all).', 'Kargil'),
  (5, 4, 'Kargil → Lamayuru → Leh', 'A long, spectacular day of around 220 km: the rock-cut Maitreya at Mulbekh, Namika La and Fotu La, Lamayuru Monastery and its \'moonland\', then along the Indus past Magnetic Hill into Leh.', 'Leh'),
  (5, 5, 'Leh · Rest & easy sightseeing', 'A slow day to acclimatise. Late afternoon visit to Shanti Stupa and Leh Palace, with a walk through Leh market.', 'Leh'),
  (5, 6, 'Monasteries of the Indus valley', 'Visit Hemis Monastery, Thiksey Monastery and Shey Palace, returning to Leh by evening. Keep sipping water and eat light.', 'Leh'),
  (5, 7, 'Leh → Khardung La → Nubra Valley', 'Drive over Khardung La (≈ 5,350 m) into Nubra. Visit Diskit Monastery and the Hunder sand dunes with their Bactrian camels.', 'Nubra Valley'),
  (5, 8, 'Nubra → Pangong Lake', 'Follow the Shyok river to Pangong Tso (around 6–7 hours, road conditions permitting). Evening on the shore of the famous high-altitude lake.', 'Pangong'),
  (5, 9, 'Pangong → Chang La → Leh', 'Return to Leh over Chang La after a sunrise at the lake. Free evening for last-minute shopping and a farewell dinner.', 'Leh'),
  (5, 10, 'Departure from Leh', 'Drop at Leh airport for your flight home. (The Srinagar–Leh road is usually open from about May to October, depending on snow clearance on Zojila.)', NULL),
  (6, 1, 'Arrive Jammu → Katra', 'Pick-up from Jammu railway station or airport and drive about 50 km (1.5–2 hours) to Katra. Complete your yatra registration and rest — many pilgrims begin the climb late at night or early morning.', 'Katra'),
  (6, 2, 'Yatra to Bhawan & Bhairon', 'Walk the roughly 12–13 km path from Katra to the Bhawan, or use a pony, palki or battery car on sections. After darshan, continue to Bhairon temple on foot or by ropeway, then return to Katra to rest.', 'Katra'),
  (6, 3, 'Katra → Jammu · Departure', 'After breakfast, drive back to Jammu. Visit Raghunath Temple if time allows before your drop at the railway station or airport.', NULL),
  (7, 1, 'Arrive Jammu → Katra', 'Pick-up in Jammu and drive to Katra (about 1.5–2 hours). Complete your yatra registration and rest for the climb.', 'Katra'),
  (7, 2, 'Vaishno Devi darshan', 'Trek to the Bhawan for darshan, continuing to Bhairon temple, then return to Katra. Ponies, palkis, battery cars and helicopter services are available at extra cost.', 'Katra'),
  (7, 3, 'Katra → Patnitop', 'A relaxed 3-hour drive into the hills to Patnitop (≈ 2,000 m). Afternoon walks in the deodar forest or a short excursion to Nathatop.', 'Patnitop'),
  (7, 4, 'Patnitop → Srinagar', 'Continue on the Jammu–Srinagar highway via Ramban, Banihal and the Navyug tunnel into the Kashmir valley (around 6–7 hours). Check in to your houseboat or hotel.', 'Srinagar'),
  (7, 5, 'Srinagar sightseeing', 'Nishat Bagh, Shalimar Bagh, Chashme Shahi and Hazratbal shrine, followed by an evening shikara ride on Dal Lake.', 'Srinagar'),
  (7, 6, 'Gulmarg day trip', 'Day excursion to Gulmarg (about 50 km each way). Ride the Gulmarg Gondola, enjoy the meadows or snow depending on season, and return to Srinagar.', 'Srinagar'),
  (7, 7, 'Srinagar → Pahalgam', 'Drive to Pahalgam via the saffron fields of Pampore and the Awantipora ruins. Evening by the Lidder river.', 'Pahalgam'),
  (7, 8, 'Pahalgam valleys', 'Visit Aru Valley, Betaab Valley and Chandanwari by local union cab, or enjoy a leisurely day in Pahalgam.', 'Pahalgam'),
  (7, 9, 'Pahalgam → Srinagar airport', 'Drive back to Srinagar (about 2.5–3 hours) for your drop at Srinagar airport.', NULL),
  (8, 1, 'Arrive Jammu · City of Temples', 'Pick-up from Jammu railway station or airport. Visit Raghunath Temple and Ranbireshwar Temple, then Bahu Fort and the Bawe Wali Mata temple, ending at the terraced Bagh-e-Bahu gardens above the Tawi.', 'Jammu'),
  (8, 2, 'Dogra heritage → Patnitop', 'Morning at the Mubarak Mandi palace complex and Amar Mahal Palace, former seats of the Dogra rulers. Then drive about 110 km (3–3.5 hours) up to Patnitop.', 'Patnitop'),
  (8, 3, 'Sanasar & Nathatop', 'Drive to the cup-shaped meadows of Sanasar, about 20 km away, for walks and paragliding in season. Stop at Nathatop viewpoint and the Nag temple on the way back.', 'Patnitop'),
  (8, 4, 'Patnitop → Jammu · Departure', 'Drive back to Jammu, stopping at Kud for its well-known patisa sweet, and drop at the railway station or airport.', NULL);

-- Testimonials (SAMPLE reviews — replace with real ones in the admin panel)
INSERT INTO testimonials (`name`, `from_city`, `trip`, `quote`, `rating`, `status`, `sort_order`) VALUES
  ('Priya S.', 'Pune', 'Kashmir Honeymoon', 'The houseboat night and the candle-light shikara were the highlight of our honeymoon. Our driver was patient, knew every stop and never made us feel rushed.', 5, 'published', 10),
  ('Rahul M.', 'Bengaluru', 'Ladakh High Passes', 'The rest day in Leh made a real difference — we felt fine crossing Khardung La. Permits were sorted before we landed and the team checked in with us on WhatsApp every day.', 5, 'published', 20),
  ('Anita K.', 'Ahmedabad', 'Jammu, Katra & Kashmir', 'Travelling with my parents, I wanted something comfortable. Katra was well organised, and the drive to Srinagar via Patnitop broke the journey nicely.', 5, 'published', 30),
  ('Vikram T.', 'Delhi', 'Kashmir Winter Snow', 'Gulmarg in January was magical. The gondola had a weather delay one morning, but the driver adjusted our plan and we still got our ski lesson in.', 4, 'published', 40);

-- FAQs
INSERT INTO faqs (`question`, `answer`, `status`, `sort_order`) VALUES
  ('What is the best time to visit Kashmir?', 'Kashmir is a year-round destination. March to May brings tulips, blossoms and pleasant days; June to August is ideal for green meadows, Sonamarg and the Srinagar–Leh road; September to November has clear skies and golden chinar trees; and December to February is the time for snow and skiing in Gulmarg. Ladakh is best visited from about May to September.', 'published', 10),
  ('Is Kashmir safe for tourists?', 'Lakhs of domestic and international tourists visit Kashmir every year, and the main tourist areas — Srinagar, Gulmarg, Pahalgam and Sonamarg — have a strong tourism and security presence. As with any mountain destination, conditions can change, so we keep an eye on local advisories, road and weather updates, and adjust your plan when needed. Our local team stays in touch with you throughout the trip.', 'published', 20),
  ('What is included in your packages?', 'Most packages include accommodation on twin sharing, daily breakfast and dinner, a private cab with driver for the whole trip, airport or railway transfers, sightseeing as per the itinerary, and driver allowances, tolls and parking. Each package page lists its exact inclusions and exclusions — things like flights, Gulmarg Gondola tickets, pony rides and local union cabs are usually extra.', 'published', 30),
  ('How do I book a trip?', 'Send us a message on WhatsApp or call us with your travel dates, number of travellers and the kind of trip you have in mind. We will share a detailed quote and itinerary, and once you are happy with it, we share the booking confirmation details, payment and cancellation terms directly with you.', 'published', 40),
  ('How do I deal with altitude sickness in Ladakh?', 'Leh sits at about 3,500 m, so our Ladakh itineraries begin with a full rest day after you fly in. Drink plenty of water, avoid alcohol and exertion for the first 48 hours, and ascend gradually — the Srinagar–Leh road trip gains height more slowly. If you have a heart, lung or blood-pressure condition, consult your doctor before travelling, and tell us immediately if you feel unwell on the trip.', 'published', 50),
  ('Do I need a permit for Nubra Valley and Pangong Lake?', 'Yes. Protected areas such as Nubra Valley and Pangong Tso require a permit issued by the Leh administration (commonly called the Inner Line Permit; foreign nationals need a Protected Area Permit). We arrange it for you on our Ladakh packages — just share a copy of your government photo ID in advance. Government fees and rules can change and are charged as applicable.', 'published', 60),
  ('Why do I need local union taxis at Gulmarg, Pahalgam and Sonamarg?', 'At Pahalgam, Sonamarg and parts of Gulmarg, local taxi unions operate the vehicles to certain sightseeing points — for example Aru, Betaab Valley and Chandanwari from Pahalgam, or Zero Point beyond Sonamarg. Outside vehicles, including ours, are not permitted on these stretches, so union cabs and pony rides are paid locally at the fixed union rates and are listed as exclusions in our packages.', 'published', 70),
  ('Can you customise an itinerary for us?', 'Absolutely. Every package can be tailored — add or remove destinations, change the number of nights, upgrade hotels or houseboats, or switch vehicles. Tell us your dates, group size and budget and we will plan a trip around you.', 'published', 80);

-- Site settings
INSERT INTO settings (`key`, `value`) VALUES
  ('site_name', 'Reyaan Trip Holiday'),
  ('tagline', 'Explore • Travel • Create Memories'),
  ('description', 'Reyaan Trip Holiday is a Srinagar-based travel company crafting tours across Kashmir, Ladakh, Katra and Jammu — houseboats, snow, high passes and pilgrimages, with our own vehicles and local drivers.'),
  ('phone_primary', '+91 60060 45211'),
  ('phone_secondary', '+91 94197 45211'),
  ('whatsapp_number', '916006045211'),
  ('email_primary', 'reyaantripholidaytravel@gmail.com'),
  ('email_secondary', 'reyaanfida10@gmail.com'),
  ('address_1_line1', 'Near Jammu and Kashmir Bank'),
  ('address_1_line2', 'Nowgam, Srinagar'),
  ('address_2_line1', 'Near Nowgam Bypass Chowk'),
  ('address_2_line2', 'Srinagar, J&K 190015'),
  ('map_query', 'Nowgam Bypass Chowk, Srinagar 190015'),
  ('instagram_url', ''),
  ('facebook_url', ''),
  ('youtube_url', '');

SET FOREIGN_KEY_CHECKS = 1;
