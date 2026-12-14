# Tropiq: plant care

A web app (prototype) for tracking plant care: watering, feeding, diagnosis and propagation, for indoor plants, gardens and small farms.

## Features
- **Care engine:** each plant's watering interval comes from a base value for its species, adjusted for pot size, pot material, drainage, light, season, temperature and humidity. The app shows the breakdown ("Why every X days").
- **Learns from you:** every time you water, you log how the soil felt (dry, damp, wet), and the schedule adjusts itself.
- **Climate:** pick a location, or enter your own weekly averages. The season follows the hemisphere.
- **Diagnosis:** tick symptoms in four categories (Leaves, Roots and stem, Pests, Growth), answer follow-up questions, get a likely cause, treatment and schedule changes. Also gives a ready-made prompt to get a second opinion from any AI assistant.
- **Propagation:** tracks cuttings through five stages, reminds you to change the water, and suggests propagating (for example rescue cuttings after root rot).
- **Learn:** plants, propagation, pests and weeds, with toxicity warnings for pets and children.
- **Community:** messages disappear after 2 or 24 hours. Everything is free during launch.
- **Event-driven:** every action is an event in a log. Schedules and plant health are worked out from that log.

- **Grow guide:** what to sow, plant out and harvest each month for two climate zones (cold winters like Poland; summer rains like Eswatini). Warns when a new outdoor plant is out of season.
- **Installable app (PWA):** add it to the home screen, it opens offline, and it can show today's tasks as a notification when opened.

## Run it
It's a static site. Open `index.html` through any local server, e.g.

```
python -m http.server
```

or turn on GitHub Pages (Settings → Pages → branch `main`, folder `/`). On the live https link, phones offer "Add to Home screen" / "Install app".

## Accounts and sync (Supabase)
- Sign up with email and password; your garden syncs to Supabase (EU, Frankfurt) and appears on every device you log in on.
- First login on a phone uploads only the plants you added yourself, never the sample plants.
- Photos go to a private storage bucket, one folder per user.
- Community messages are shared live between signed-in users and expire after 2 or 24 hours.
- Database setup: run `supabase/schema.sql` (and optionally `supabase/cleanup.sql`) in the Supabase SQL Editor.
- The key in `index.html` is the public (publishable) key. Never commit the secret / service_role key.
- Cloud features run only on the live site (github.io) or localhost.

## Still prototype only
- Weather and ESP32 sensor readings are simulated.
- Photos in `img/` are placeholders. Replace them with licensed photos (e.g. your own, Unsplash or Pexels) before going public.

## Next steps
Backend (Supabase or Firebase) for accounts, sync and push reminders; a live weather API; ESP32 firmware posting soil moisture, temperature and light.
