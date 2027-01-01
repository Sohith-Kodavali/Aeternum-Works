-- ============================================================================
--  Aeternum Works — Client Space schema
--  Run in: Supabase Dashboard → SQL Editor → New query → Run
--  Safe to run more than once (idempotent).
-- ============================================================================

create extension if not exists pgcrypto;

-- ---------------------------------------------------------------------------
-- settings  (restores the missing key/value table used by admin.html)
-- ---------------------------------------------------------------------------
create table if not exists public.settings (
  id    bigserial primary key,
  key   text unique not null,
  value text
);

-- ---------------------------------------------------------------------------
-- client_tasks  (the checklist: Session -> Week(phase) -> Task)
-- ---------------------------------------------------------------------------
create table if not exists public.client_tasks (
  id          uuid primary key default gen_random_uuid(),
  client_id   text not null,                         -- e.g. 'envirosystech'
  session     text,                                  -- top group, e.g. 'Session 1 — Weeks 1–2'
  phase       text not null,                         -- the "week", e.g. 'Week 1 — Content, Pages & Link Completion'
  title       text not null,
  description text,
  status      text not null default 'pending',       -- pending | in_progress | done | blocked
  sort_order  integer not null default 0,
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now()
);

-- ---------------------------------------------------------------------------
-- client_comments
--   scope is decided by which keys are set:
--     task_id set               -> task comment
--     phase set, no task_id     -> week comment
--     session set, no phase     -> session comment
--     none set                  -> general comment
-- ---------------------------------------------------------------------------
create table if not exists public.client_comments (
  id         uuid primary key default gen_random_uuid(),
  client_id  text not null,
  session    text,
  phase      text,
  task_id    uuid references public.client_tasks(id) on delete cascade,
  author     text not null default 'Client',
  body       text not null,
  created_at timestamptz not null default now()
);

-- bring older installations up to date (no-op on a fresh run)
alter table public.client_tasks    add column if not exists session text;
alter table public.client_comments add column if not exists session text;
alter table public.client_comments add column if not exists phase   text;

create index if not exists client_tasks_client_idx    on public.client_tasks (client_id, sort_order);
create index if not exists client_comments_client_idx on public.client_comments (client_id, created_at);

-- ---------------------------------------------------------------------------
-- client_projects  (Project Details pane — one row per client)
-- ---------------------------------------------------------------------------
create table if not exists public.client_projects (
  client_id     text primary key,                     -- e.g. 'envirosystech'
  name          text,                                 -- project / brand name shown in the hero
  tagline       text,                                 -- one-line summary
  status        text not null default 'active',       -- active | in_progress | completed | on_hold
  description   text,                                 -- longer "about this project" paragraph
  industry      text,
  services      text[] default '{}',                  -- scope chips, e.g. {SEO,"Web Development"}
  project_lead  text,
  contact_name  text,
  contact_email text,
  contact_phone text,
  website       text,
  location      text,
  start_date    date,
  due_date      date,
  created_at    timestamptz not null default now(),
  updated_at    timestamptz not null default now()
);

-- ---------------------------------------------------------------------------
-- client_invoices  (Payment Invoices pane)
-- ---------------------------------------------------------------------------
create table if not exists public.client_invoices (
  id          uuid primary key default gen_random_uuid(),
  client_id   text not null,
  invoice_no  text not null,                          -- e.g. 'INV-2026-001'
  title       text,                                   -- e.g. 'Session 1 — Website audit & fixes'
  period      text,                                   -- e.g. 'Session 1 · Weeks 1–2'
  amount      numeric(12,2) not null default 0,
  currency    text not null default 'USD',
  status      text not null default 'pending',        -- draft | pending | paid | overdue
  issue_date  date,
  due_date    date,
  paid_at     timestamptz,
  notes       text,
  file_url    text,                                   -- public/link URL to the invoice PDF
  created_at  timestamptz not null default now()
);

create index if not exists client_projects_client_idx on public.client_projects (client_id);
create index if not exists client_invoices_client_idx on public.client_invoices (client_id, issue_date);

-- ---------------------------------------------------------------------------
-- Row Level Security
--   The console talks to Supabase with the anon key, so anon needs access.
--   NOTE: this means anyone holding the anon key can read/write these rows.
--   The page is still gated by the access ID + project name, but for anything
--   sensitive, move to Supabase Auth + per-user policies later.
-- ---------------------------------------------------------------------------
alter table public.settings        enable row level security;
alter table public.client_tasks    enable row level security;
alter table public.client_comments enable row level security;
alter table public.client_projects enable row level security;
alter table public.client_invoices enable row level security;

drop policy if exists settings_all on public.settings;
create policy settings_all on public.settings
  for all using (true) with check (true);

drop policy if exists client_tasks_all on public.client_tasks;
create policy client_tasks_all on public.client_tasks
  for all using (true) with check (true);

drop policy if exists client_comments_all on public.client_comments;
create policy client_comments_all on public.client_comments
  for all using (true) with check (true);

drop policy if exists client_projects_all on public.client_projects;
create policy client_projects_all on public.client_projects
  for all using (true) with check (true);

drop policy if exists client_invoices_all on public.client_invoices;
create policy client_invoices_all on public.client_invoices
  for all using (true) with check (true);

-- Explicit grants so the anon key can actually use the new tables/sequences
grant usage on schema public to anon, authenticated;
grant all privileges on public.settings        to anon, authenticated;
grant all privileges on public.client_tasks    to anon, authenticated;
grant all privileges on public.client_comments to anon, authenticated;
grant all privileges on public.client_projects to anon, authenticated;
grant all privileges on public.client_invoices to anon, authenticated;
grant all privileges on all sequences in schema public to anon, authenticated;

-- ---------------------------------------------------------------------------
-- updated_at trigger for tasks
-- ---------------------------------------------------------------------------
create or replace function public.touch_updated_at() returns trigger as $$
begin
  new.updated_at = now();
  return new;
end;
$$ language plpgsql;

drop trigger if exists client_tasks_touch on public.client_tasks;
create trigger client_tasks_touch
  before update on public.client_tasks
  for each row execute function public.touch_updated_at();

drop trigger if exists client_projects_touch on public.client_projects;
create trigger client_projects_touch
  before update on public.client_projects
  for each row execute function public.touch_updated_at();

-- ============================================================================
--  SEED — Envirosys Technologies, LLC  (client_id = 'envirosystech')
-- ============================================================================
delete from public.client_tasks where client_id = 'envirosystech';

insert into public.client_tasks (client_id, session, phase, title, description, status, sort_order) values

-- ── Session 1 · Weeks 1–2 ──────────────────────────────────────────────────
('envirosystech','Session 1 — Weeks 1–2','Week 1 — Content, Pages & Link Completion','Full website audit & issue register','30 issues verified live across navigation, site configuration, content and technical SEO.', 'done', 10),
('envirosystech','Session 1 — Weeks 1–2','Week 1 — Content, Pages & Link Completion','Fix footer navigation links','Repoint the 5 wrong footer links (/civil, /construction, /sustainability, /energy-efficiency, /new-page) to the correct page URLs.', 'in_progress', 20),
('envirosystech','Session 1 — Weeks 1–2','Week 1 — Content, Pages & Link Completion','Footer "Services" link + services page','Make "Services" a real link, unlock the password-protected /services page and resolve the /services-1 redirect.', 'pending', 30),
('envirosystech','Session 1 — Weeks 1–2','Week 1 — Content, Pages & Link Completion','Build Services page content','The /services page is empty. Add hub content: intro + a short section and "Learn More" button for each service area. Copy drafted in Envirosys_New_Page_Content_Services.md.', 'pending', 35),
('envirosystech','Session 1 — Weeks 1–2','Week 1 — Content, Pages & Link Completion','Fix empty "Contact Us" buttons','4 empty buttons on Environmental & Sustainability + 2 more on the About page → point them all to /contact.', 'pending', 40),
('envirosystech','Session 1 — Weeks 1–2','Week 1 — Content, Pages & Link Completion','Build missing page: Health & Specialized Development','The page is referenced in the menu and Contact page but returns 404. Copy is drafted and ready to paste.', 'pending', 50),
('envirosystech','Session 1 — Weeks 1–2','Week 1 — Content, Pages & Link Completion','Fix typos & formatting','"Technoligies" → Technologies; remove the duplicated "enabling resilient ecosystems"; fix "in** **AI"; add the missing spaces after periods.', 'pending', 60),
('envirosystech','Session 1 — Weeks 1–2','Week 1 — Content, Pages & Link Completion','Fix footer copy & logo alt text','Add the missing comma ("engineering, energy") and set the footer logo alt text.', 'pending', 70),
('envirosystech','Session 1 — Weeks 1–2','Week 1 — Content, Pages & Link Completion','Correct duplicate & mismatched headings','Contact page duplicate H1; near-identical homepage headings; Engineering page headings reordered to match their content.', 'pending', 80),
('envirosystech','Session 1 — Weeks 1–2','Week 1 — Content, Pages & Link Completion','Replace footer logo','The current footer logo is imported from a different Squarespace site — re-upload the correct one.', 'pending', 90),
('envirosystech','Session 1 — Weeks 1–2','Week 1 — Content, Pages & Link Completion','Standardize page naming','Use one name everywhere: "Specialized Consulting & Training".', 'pending', 100),
('envirosystech','Session 1 — Weeks 1–2','Week 1 — Content, Pages & Link Completion','Update images on the Services page','Replace the repeated stock image in each /services section with distinct, relevant images (ideally real Envirosys imagery).', 'pending', 102),
('envirosystech','Session 1 — Weeks 1–2','Week 1 — Content, Pages & Link Completion','Update images on the Health page','Add or replace images on the Health & Specialized Development page once it is built.', 'pending', 104),
('envirosystech','Session 1 — Weeks 1–2','Week 2 — Technical SEO Foundation','Fix region / country / time zone','Currently set to Pakistan / Punjab / Asia-Karachi. Change to United States / Maryland / Eastern Time.', 'pending', 110),
('envirosystech','Session 1 — Weeks 1–2','Week 2 — Technical SEO Foundation','Add Organization + LocalBusiness schema','Add JSON-LD structured data via Code Injection (requires the Core plan or higher).', 'pending', 120),
('envirosystech','Session 1 — Weeks 1–2','Week 2 — Technical SEO Foundation','Set up Google Analytics 4','Add the GA4 measurement ID via the built-in integration.', 'pending', 130),
('envirosystech','Session 1 — Weeks 1–2','Week 2 — Technical SEO Foundation','Fix social media links','All 4 icons point at platform homepages — replace with the real company profiles.', 'pending', 140),
('envirosystech','Session 1 — Weeks 1–2','Week 2 — Technical SEO Foundation','Clean URLs & redirects','Tidy up slugs and make sure every redirect lands on the right page.', 'pending', 150),
('envirosystech','Session 1 — Weeks 1–2','Week 2 — Technical SEO Foundation','Sitemap & Search Console','Sitemap is auto-generated — submit it to Google Search Console and monitor indexing.', 'pending', 160),
('envirosystech','Session 1 — Weeks 1–2','Week 2 — Technical SEO Foundation','Verify pages are indexed (Search Console)','In Search Console → Indexing → Pages: 1 page (/home) shows ''Alternate page with proper canonical'' (expected, no action); 4 pages show ''Discovered – currently not indexed''. Use URL Inspection → Request Indexing for key URLs (/ , /services, /health-specialized-development, and the service pages), then re-check until they move to Indexed.', 'pending', 162),
('envirosystech','Session 1 — Weeks 1–2','Week 2 — Technical SEO Foundation','Make the Services menu item clickable','Clicking ''Services'' in the top menu should open the /services page, while hovering still reveals the service sub-links. Squarespace 7.1 folder titles are not clickable by design. Fix options: (a) a small Code Injection snippet (needs Core plan or higher), or (b) add a ''Services overview'' link as the first item inside the dropdown (works on any plan).', 'pending', 165),
('envirosystech','Session 1 — Weeks 1–2','Week 2 — Technical SEO Foundation','Page speed & mobile review','Check performance and mobile experience, fix what slows the site down.', 'pending', 170),
('envirosystech','Session 1 — Weeks 1–2','Week 2 — Technical SEO Foundation','Add ad / promo videos','Client wants to add promo/ad videos in place of some images. Use Video blocks (click-to-play) or background video where appropriate; embed via YouTube/Vimeo for longer clips to protect page speed.', 'pending', 175),

-- ── Session 2 · Weeks 3–4 ──────────────────────────────────────────────────
('envirosystech','Session 2 — Weeks 3–4','Week 3 — On-Page Optimization','Keyword research','Research keywords for the consulting / engineering / AI niche and service areas.', 'pending', 180),
('envirosystech','Session 2 — Weeks 3–4','Week 3 — On-Page Optimization','Optimize title tags & meta descriptions','Rewrite the title and meta description on every page.', 'pending', 190),
('envirosystech','Session 2 — Weeks 3–4','Week 3 — On-Page Optimization','Heading hierarchy & keyword placement','Put keywords in headings and fix the H1 → H2 → H3 structure.', 'pending', 200),
('envirosystech','Session 2 — Weeks 3–4','Week 3 — On-Page Optimization','Internal linking structure','Link related pages together so every page connects.', 'pending', 210),
('envirosystech','Session 2 — Weeks 3–4','Week 3 — On-Page Optimization','Image alt-text optimization','Add descriptive alt text to all meaningful images.', 'pending', 220),
('envirosystech','Session 2 — Weeks 3–4','Week 3 — On-Page Optimization','Content quality pass','Tighten and improve the wording across the site.', 'pending', 230),
('envirosystech','Session 2 — Weeks 3–4','Week 4 — Local SEO & Content','Google Business Profile setup','Create and optimize the profile for Gaithersburg, MD.', 'pending', 240),
('envirosystech','Session 2 — Weeks 3–4','Week 4 — Local SEO & Content','NAP consistency & citations','Make name, address and phone consistent across directories.', 'pending', 250),
('envirosystech','Session 2 — Weeks 3–4','Week 4 — Local SEO & Content','MBE / SBE / DBE trust signals','Surface the certifications as trust signals on the site.', 'pending', 260),
('envirosystech','Session 2 — Weeks 3–4','Week 4 — Local SEO & Content','Keyword-to-page mapping','Map each target keyword to the page that should rank for it.', 'pending', 270),
('envirosystech','Session 2 — Weeks 3–4','Week 4 — Local SEO & Content','Service page optimization','Optimize each service page for its target terms.', 'pending', 280),
('envirosystech','Session 2 — Weeks 3–4','Week 4 — Local SEO & Content','Content roadmap','Plan the content that will grow search traffic over time.', 'pending', 290),

-- ── Session 3 · Week 5 ─────────────────────────────────────────────────────
('envirosystech','Session 3 — Week 5','Week 5 — Off-Page, Reporting & Handover','Backlink opportunity research','Find relevant sites and directories to earn links from.', 'pending', 300),
('envirosystech','Session 3 — Week 5','Week 5 — Off-Page, Reporting & Handover','Directory & citation submissions','Submit the business to relevant directories.', 'pending', 310),
('envirosystech','Session 3 — Week 5','Week 5 — Off-Page, Reporting & Handover','Search Console + Analytics dashboards','Set up the reporting dashboards.', 'pending', 320),
('envirosystech','Session 3 — Week 5','Week 5 — Off-Page, Reporting & Handover','Baseline ranking & performance report','Record the starting position to measure progress against.', 'pending', 330),
('envirosystech','Session 3 — Week 5','Week 5 — Off-Page, Reporting & Handover','Final before / after audit','Deliver the completed audit document.', 'pending', 340),
('envirosystech','Session 3 — Week 5','Week 5 — Off-Page, Reporting & Handover','Handover session & documentation','Walk the client through everything and hand over the docs.', 'pending', 350);

-- ============================================================================
--  SEED — Envirosys project details + paid invoices
--  (clients.html ships the same values as a local fallback, so the pane works
--   even before these tables exist. Running this makes the DB the source.)
-- ============================================================================
insert into public.client_projects
  (client_id, name, tagline, status, services)
values
  ('envirosystech',
   'Envirosys Technologies, LLC',
   'Website audit, technical SEO and on-page optimization for a Maryland-based environmental & engineering consultancy.',
   'active',
   array['Website audit','Technical SEO','On-page SEO','Local SEO','Content'])
on conflict (client_id) do update set
  name=excluded.name, tagline=excluded.tagline, status=excluded.status,
  services=excluded.services,
  description=null, industry=null, location=null;

delete from public.client_invoices where client_id = 'envirosystech';

insert into public.client_invoices
  (client_id, invoice_no, title, period, amount, currency, status, issue_date, due_date, paid_at, notes, file_url)
values
  ('envirosystech','INV-2026-004','Final payment — project completion','Final balance · Project close-out',
   300.00,'USD','paid','2026-12-20','2026-12-20','2026-12-20 21:00+05:30',
   'Balance payment · $300.00 received · Project fully paid',null),
  ('envirosystech','INV-2026-003','Session 3 — Off-page SEO & handover','Session 3 · Week 5',
   350.00,'USD','paid','2026-11-28','2026-11-28','2026-11-28 22:09+05:30',
   'IMPS transfer · Ref #633222818045 · ₹32,334.00 received','envirosys/invoices/payment-28-nov.jpeg'),
  ('envirosystech','INV-2026-001','Session 1 — Website audit & fixes','Session 1 · Weeks 1–2',
   50.00,'USD','paid','2026-10-05','2026-10-05','2026-10-05 21:42+05:30',
   'UPI transfer · Txn #X37AQPAT · ₹4,804.00 received','envirosys/invoices/payment-05-oct.jpeg'),
  ('envirosystech','INV-2026-002','Session 2 — On-page & local SEO','Session 2 · Weeks 3–4',
   200.00,'USD','paid','2026-10-16','2026-10-16','2026-10-16 20:40+05:30',
   'UPI transfer · Txn #XWT3PZPG · ₹18,869.00 received','envirosys/invoices/payment-16-oct.jpeg');

-- Contract total (900 USD) is set in clients.html → PROJECT_TOTALS.
-- ============================================================================
--  Done. Refresh clients.html — the Envirosys workspace shows Session ->
--  Week -> Task, each with its own comment box.
-- ============================================================================

-- ============================================================================
--  PROJECT DETAILS — template (fill in, then run once per client)
--  client_id: 'envirosystech' | 'zyppyn'
-- ============================================================================
-- insert into public.client_projects
--   (client_id, name, tagline, status, description, industry, services,
--    project_lead, contact_name, contact_email, contact_phone, website, location,
--    start_date, due_date)
-- values
--   ('envirosystech',
--    'Envirosys Technologies',
--    'One-line summary of the engagement.',
--    'active',
--    'Longer paragraph describing the project, scope and goals.',
--    'Environmental & engineering consulting',
--    array['Website audit','Technical SEO','On-page SEO','Local SEO','Content'],
--    'Project lead name',
--    'Client contact name',
--    'contact@example.com',
--    '+1 555 000 0000',
--    'https://example.com',
--    'Gaithersburg, Maryland, USA',
--    '2026-01-05',
--    '2026-02-06')
-- on conflict (client_id) do update set
--   name=excluded.name, tagline=excluded.tagline, status=excluded.status,
--   description=excluded.description, industry=excluded.industry, services=excluded.services,
--   project_lead=excluded.project_lead, contact_name=excluded.contact_name,
--   contact_email=excluded.contact_email, contact_phone=excluded.contact_phone,
--   website=excluded.website, location=excluded.location,
--   start_date=excluded.start_date, due_date=excluded.due_date;

-- ============================================================================
--  PAYMENT INVOICES — template
--  status: draft | pending | paid | overdue
-- ============================================================================
-- insert into public.client_invoices
--   (client_id, invoice_no, title, period, amount, currency, status, issue_date, due_date, file_url)
-- values
--   ('envirosystech',
--    'INV-2026-001',
--    'Session 1 — Website audit & fixes',
--    'Session 1 · Weeks 1–2',
--    1200.00,
--    'USD',
--    'pending',
--    '2026-01-05',
--    '2026-01-19',
--    null);

-- ============================================================================
--  SEED — Project 2 · Meher Baba DC & Huma Foundation
--  client_id: 'humafoundation' | 'meherbaba' (checklists)
--  Quotation $1,650 (3 × $550 milestones) + invoices live in clients.html
--  (PROJECT_TOTALS / LOCAL_INVOICES / LOCAL_PROJECTS) — client_id 'foundation-seo'
-- ============================================================================
delete from public.client_tasks where client_id in ('humafoundation','meherbaba');

insert into public.client_tasks (client_id, session, phase, title, description, status, sort_order) values
('humafoundation','Session 1 — Weeks 1–2','Week 1 — Audit & Technical Foundation','Full audit & 20-issue register','20 issues verified live across content, headings, images, analytics and technical SEO — baseline captured 21 December 2026.','done',10),
('humafoundation','Session 1 — Weeks 1–2','Week 1 — Audit & Technical Foundation','Confirm Squarespace plan level','Confirm which Squarespace plan the site is on — Basic does not include Code Injection or URL redirects, which affects schema and redirect fixes.','pending',20),
('humafoundation','Session 1 — Weeks 1–2','Week 1 — Audit & Technical Foundation','Fix duplicate home page in sitemap','The sitemap lists /home as well as the root URL. Keep the root homepage (https://www.humafoundation.org/) and remove /home from the sitemap.','pending',30),
('humafoundation','Session 1 — Weeks 1–2','Week 1 — Audit & Technical Foundation','Decide the Donate page URL','The donation page currently sits at /contact-1. Move it to /donate — with a redirect where the plan allows, otherwise a signpost page.','pending',40),
('humafoundation','Session 1 — Weeks 1–2','Week 1 — Audit & Technical Foundation','Heading structure','Add one clear H1 on the homepage, reduce the About page from eight H1s to one, and add H2 sections on the four program pages.','pending',50),
('humafoundation','Session 1 — Weeks 1–2','Week 1 — Audit & Technical Foundation','Upload brand favicon','Replace the default Squarespace favicon with the Huma Foundation brand icon.','pending',60),
('humafoundation','Session 1 — Weeks 1–2','Week 1 — Audit & Technical Foundation','GA4 + Search Console','Create the GA4 property, install the tracking tag, verify Search Console, submit the sitemap and link GA4 with Search Console.','pending',70),
('humafoundation','Session 1 — Weeks 1–2','Week 1 — Audit & Technical Foundation','Speed & mobile baseline','Record PageSpeed Insights scores for the homepage (its HTML is about 2.9 MB) — plan image compression and a hero review.','pending',80),
('humafoundation','Session 1 — Weeks 1–2','Week 1 — Audit & Technical Foundation','Schema eligibility check','If Code Injection is available on the plan, add Organization / NGO structured data (name, URL, logo, EIN, sameAs, address). Otherwise record it as a platform limit.','pending',90),
('humafoundation','Session 1 — Weeks 1–2','Week 2 — On-Page Optimization','Keyword research (~30 terms)','Research around 30 target terms for the nonprofit, its programs and Gaithersburg / Maryland searches — youth arts programs Maryland, mindfulness workshops Gaithersburg, sustainable living workshops, donate nonprofit Gaithersburg, volunteer Gaithersburg and more.','pending',100),
('humafoundation','Session 1 — Weeks 1–2','Week 2 — On-Page Optimization','Keyword-to-page map','Assign one primary and two to three secondary keywords to each of the 10 pages — no page competing with another for the same term.','pending',110),
('humafoundation','Session 1 — Weeks 1–2','Week 2 — On-Page Optimization','Rewrite title tags (all 10 pages)','Rewrite all 10 titles within 60 characters, including the site-title suffix, and make sure the homepage title carries a keyword.','pending',120),
('humafoundation','Session 1 — Weeks 1–2','Week 2 — On-Page Optimization','Write meta descriptions (all 10 pages)','Write a unique meta description for every page, 140–160 characters.','pending',130),
('humafoundation','Session 1 — Weeks 1–2','Week 2 — On-Page Optimization','Heading hierarchy pass','One H1 per page, H2 sections and H3 under each H2 — using real heading styles.','pending',140),
('humafoundation','Session 1 — Weeks 1–2','Week 2 — On-Page Optimization','Internal linking','Link the program pages as a hub, add calls to action to Donate and Contact, and link words that already exist on the page.','pending',150),
('humafoundation','Session 1 — Weeks 1–2','Week 2 — On-Page Optimization','Image alt text','Add descriptive alt text to the 46 images that are missing it; keep decorative icons with an empty alt.','pending',160),
('humafoundation','Session 1 — Weeks 1–2','Week 2 — On-Page Optimization','Content quality pass','Fix typos such as “Save Lifes” and improve grammar, proof points and calls to action. Any health-related wording is sent to you for approval first.','pending',170),
('humafoundation','Session 2 — Weeks 3–4','Week 3 — Trust, Donor Journey & Content','Make the donation page functional','Connect a payment processor (PayPal, Stripe or Square), remove the placeholder text, fix the two H1 headings, and confirm the EIN 87-2163849 and tax-deductible wording. Needs your input.','pending',180),
('humafoundation','Session 2 — Weeks 3–4','Week 3 — Trust, Donor Journey & Content','Privacy & terms pages','Create a privacy policy and a donation/terms page, and add them to the footer — both currently return 404. Needs your content.','pending',190),
('humafoundation','Session 2 — Weeks 3–4','Week 3 — Trust, Donor Journey & Content','Nonprofit identity block','Add an identity block covering the EIN, 501(c)(3) statement, contact details and program links — leadership and impact details if supplied.','pending',200),
('humafoundation','Session 2 — Weeks 3–4','Week 3 — Trust, Donor Journey & Content','Google Business Profile eligibility check','Check whether the organisation qualifies for a Google Business Profile — only if there is an eligible physical location or in-person service. Google for Nonprofits is the alternative route.','pending',210),
('humafoundation','Session 2 — Weeks 3–4','Week 3 — Trust, Donor Journey & Content','Fix social links','Point the Facebook, Instagram and X icons to the real profiles, or remove them.','pending',220),
('humafoundation','Session 2 — Weeks 3–4','Week 3 — Trust, Donor Journey & Content','Content roadmap','Prepare 8–12 content topics: program guides, volunteer how-tos and local arts and wellness resources.','pending',230),
('humafoundation','Session 2 — Weeks 3–4','Week 4 — Authority, Reporting & Handover','Backlink & partnership research','Find Gaithersburg / Montgomery County nonprofits, arts and wellness organisations and community calendars worth partnering with. No volume quotas and no spam.','pending',240),
('humafoundation','Session 2 — Weeks 3–4','Week 4 — Authority, Reporting & Handover','Profile accuracy pass','Check Bing Places and Apple Maps listings where eligible, and make sure the social profiles are complete.','pending',250),
('humafoundation','Session 2 — Weeks 3–4','Week 4 — Authority, Reporting & Handover','Baseline report','Once GA4 is installed, record 28-day traffic, acquisition and key events (donate clicks, form submissions).','pending',260),
('humafoundation','Session 2 — Weeks 3–4','Week 4 — Authority, Reporting & Handover','Before / after audit','Re-check titles, descriptions, H1s, alt text, analytics and links on the live site.','pending',270),
('humafoundation','Session 2 — Weeks 3–4','Week 4 — Authority, Reporting & Handover','Handover + 30-day check','Handover pack with an access list and maintenance steps, then a recheck two to four weeks after launch.','pending',280),
('meherbaba','Session 1 — Weeks 1–2','Week 1 — Audit & Critical Fixes (Technical Foundation)','Full audit & 20-issue register','20 issues verified live across broken links, leftover template pages, headings, images, analytics and technical SEO — baseline captured 21 December 2026.','done',10),
('meherbaba','Session 1 — Weeks 1–2','Week 1 — Audit & Critical Fixes (Technical Foundation)','Fix /about 404','The homepage “Read More” link points to the About page, which returns a 404. Restore the About page or create a new one.','pending',20),
('meherbaba','Session 1 — Weeks 1–2','Week 1 — Audit & Critical Fixes (Technical Foundation)','Fix Donate button (401)','The homepage Donate button points to /donations-bk, which is password-protected (401). Make that page public or point Donate to a working destination.','pending',30),
('meherbaba','Session 1 — Weeks 1–2','Week 1 — Audit & Critical Fixes (Technical Foundation)','Remove / unpublish leftover template pages','/family-law and /trusts-estates are live pages of leftover law-firm template content, and /legal-terms shows a family-law glossary. Confirm they are unused, then unpublish or redirect them. Needs your confirmation.','pending',40),
('meherbaba','Session 1 — Weeks 1–2','Week 1 — Audit & Critical Fixes (Technical Foundation)','Confirm Squarespace plan level','Confirm the Squarespace plan — it determines whether redirects and Code Injection (schema) are available.','pending',50),
('meherbaba','Session 1 — Weeks 1–2','Week 1 — Audit & Critical Fixes (Technical Foundation)','Fix duplicate home page in sitemap','The sitemap lists /home as well as the root URL. Keep the root homepage and remove /home from the sitemap.','pending',60),
('meherbaba','Session 1 — Weeks 1–2','Week 1 — Audit & Critical Fixes (Technical Foundation)','Heading structure','Make “Meher Baba Washington DC” the homepage H1 and turn the quotation into a blockquote/H2. Add an H1 to the Contact page.','pending',70),
('meherbaba','Session 1 — Weeks 1–2','Week 1 — Audit & Critical Fixes (Technical Foundation)','Upload brand favicon','Replace the default Squarespace favicon with the group''s own icon.','pending',80),
('meherbaba','Session 1 — Weeks 1–2','Week 1 — Audit & Critical Fixes (Technical Foundation)','GA4 + Search Console','Create the GA4 property, install the tracking tag, verify Search Console, submit the sitemap and link GA4 with Search Console.','pending',90),
('meherbaba','Session 1 — Weeks 1–2','Week 1 — Audit & Critical Fixes (Technical Foundation)','Speed / mobile baseline','Record PageSpeed Insights scores and review the homepage image weights.','pending',100),
('meherbaba','Session 1 — Weeks 1–2','Week 1 — Audit & Critical Fixes (Technical Foundation)','Schema eligibility check','If Code Injection is available, add Organization / NGO structured data (name, URL, logo, sameAs, parent organisation = Huma Foundation). Otherwise record it as a platform limit.','pending',110),
('meherbaba','Session 1 — Weeks 1–2','Week 2 — On-Page Optimization','Keyword research (~30 terms)','Research around 30 target terms, including Meher Baba Washington DC, Meher Baba group DC / Maryland / Virginia, Meher Baba meetings, Meher Baba events, the 1956 Washington DC visit and Avatar Meher Baba.','pending',120),
('meherbaba','Session 1 — Weeks 1–2','Week 2 — On-Page Optimization','Keyword-to-page map','Assign one primary and two to three secondary keywords to each of the ~9 live pages — no page competing with another for the same term.','pending',130),
('meherbaba','Session 1 — Weeks 1–2','Week 2 — On-Page Optimization','Rewrite title tags (all pages)','Keep every title within 60 characters — the site-title suffix runs about 44 characters — and give the homepage a keyword-led title.','pending',140),
('meherbaba','Session 1 — Weeks 1–2','Week 2 — On-Page Optimization','Write meta descriptions','Write a unique meta description for every page, 140–160 characters.','pending',150),
('meherbaba','Session 1 — Weeks 1–2','Week 2 — On-Page Optimization','Heading hierarchy pass','One H1 per page. Align the Calendar page H1 (“Events”) with its title and tidy the H2/H3 levels on Highlights and Avatar.','pending',160),
('meherbaba','Session 1 — Weeks 1–2','Week 2 — On-Page Optimization','Internal linking','Fix the navigation flow, link Avatar ↔ Highlights ↔ Calendar, link Contact and Member Registration from every page, and add a call to action to Donate.','pending',170),
('meherbaba','Session 1 — Weeks 1–2','Week 2 — On-Page Optimization','Image alt text','Add alt text to the 42 images missing it (11 of 14 on the homepage alone); quote images can stay decorative with an empty alt.','pending',180),
('meherbaba','Session 1 — Weeks 1–2','Week 2 — On-Page Optimization','Content quality pass','Fix the grammar in the history paragraph, the unclosed bold in the H2 and awkward phrasing. Spiritual quotes are left unchanged.','pending',190),
('meherbaba','Session 2 — Weeks 3–4','Week 3 — Trust, Donation & Content','Donation path + wording','Confirm the relationship with Huma Foundation (EIN 87-2163849), keep the PayPal / Zelle / Venmo / cheque wording consistent, and settle where payment happens — /member-registration or /donations-bk. Needs your input.','pending',200),
('meherbaba','Session 2 — Weeks 3–4','Week 3 — Trust, Donation & Content','Privacy & terms pages','Replace the broken /legal-terms content with real privacy and terms pages, and add them to the footer. Needs your content.','pending',210),
('meherbaba','Session 2 — Weeks 3–4','Week 3 — Trust, Donation & Content','Nonprofit identity block','Add the group name, Huma Foundation parent, EIN, contact email and service area (Greater Washington DC).','pending',220),
('meherbaba','Session 2 — Weeks 3–4','Week 3 — Trust, Donation & Content','Google Business Profile eligibility check','Check whether the group qualifies for a Google Business Profile — likely only if it has an eligible physical meeting venue.','pending',230),
('meherbaba','Session 2 — Weeks 3–4','Week 3 — Trust, Donation & Content','Fix social links','Point the Facebook and Instagram icons to the real profiles, or remove them.','pending',240),
('meherbaba','Session 2 — Weeks 3–4','Week 3 — Trust, Donation & Content','Content / event roadmap','Prepare 8–12 topics: the 1956 DC visit history, meeting guides for newcomers, service-to-humanity projects and virtual events.','pending',250),
('meherbaba','Session 2 — Weeks 3–4','Week 4 — Authority, Reporting & Handover','Backlink & partnership research','Research Meher Baba centres and trusts, local interfaith and spiritual groups, and DC community calendars. No volume quotas, no spam.','pending',260),
('meherbaba','Session 2 — Weeks 3–4','Week 4 — Authority, Reporting & Handover','Profile accuracy pass','Check Bing and Apple listings where eligible, and ensure the social profiles are complete and correct.','pending',270),
('meherbaba','Session 2 — Weeks 3–4','Week 4 — Authority, Reporting & Handover','Baseline report','After GA4 is installed, record 28-day traffic, acquisition and key events (Donate clicks, Contact clicks).','pending',280),
('meherbaba','Session 2 — Weeks 3–4','Week 4 — Authority, Reporting & Handover','Before / after audit','Re-check the 404 and 401 fixes, titles, descriptions, H1s, alt text, analytics and links on the live site.','pending',290),
('meherbaba','Session 2 — Weeks 3–4','Week 4 — Authority, Reporting & Handover','Handover + 30-day check','Handover pack with an access list and maintenance steps, then a recheck two to four weeks after launch.','pending',300);

-- ============================================================================
--  Done. Refresh clients.html — the Meher/Huma workspace shows Session ->
--  Week -> Task for each website, with the shared quotation and milestones.
-- ============================================================================

-- ============================================================================
--  SOCIAL MEDIA UPDATES  (Envirosys · 30-day plan)
--  Stored in the settings key/value table — no extra table needed:
--    key:   'social_posts_envirosystech'
--    value: JSON array of { id, date, title, description, image (data URL) }
--  Admin page writes it; clients.html reads it for the Social Media Updates pane.
-- ============================================================================
