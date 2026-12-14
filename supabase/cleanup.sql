-- Optional: delete expired community messages every hour.
-- First turn on pg_cron: Database -> Extensions -> search "pg_cron" -> enable.
-- Then run this in the SQL Editor. (Expired messages are already hidden from users
-- by the security rules; this just keeps the table small.)
select cron.schedule(
  'delete-expired-messages',
  '0 * * * *',
  $$ delete from public.messages where expires_at < now() $$
);
