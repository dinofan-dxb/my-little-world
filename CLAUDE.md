# My Little World

A cozy, kid-friendly 3D island-building game in the browser. Keep everything child-friendly.
It started as one of the games in Frank's Mini Games (`D:\Claude Code Projects\franks-mini-games`, `site/games/mylittleworld.html`) and is now its own website.

## Files
- `public/index.html` is the whole game: HTML, CSS and JavaScript in one file. Three.js r128 comes from cdnjs, Supabase JS from jsdelivr.
- `supabase/*.sql` sets up the multiplayer tables (`mlw_servers`, `mlw_areas`) and the `mlw_merge` function. Run them in order (`mlw.sql`, `mlw_v2.sql`, `mlw_v3.sql`) only when setting up a new Supabase project.
- `vercel.json` tells Vercel to serve the `public` folder as-is (no build step).

## Multiplayer
Servers are stored in the same Supabase project as Frank's Mini Games, so a server code works on both websites.
On claude.ai, multiplayer is blocked, so the game tells players to go to `FMG_SITE` (https://my-little-world-chi.vercel.app). If the Vercel address changes, update `FMG_SITE` in `public/index.html`.

## Saves
Solo worlds are saved in the browser's localStorage (`mlw1`). Saves do not move between websites by themselves; players can move a world with the in-game save code ("Save code" button, then paste it on the new site).

## Viewing it
Open `public/index.html` in a browser, or run `npx serve public` and go to the address it prints.

## Publishing
Vercel deploys the `public` folder on every push to `main`.
