# Neighborhood Kart — Free GitHub Pages Link (Text-Shareable)

Prepared by **Launch** so you can text a single clickable HTTPS link (`https://<your-username>.github.io/<repo>/`) to anyone — opens straight in iPhone Safari with zero Mac and zero App Store needed.

## 3 Steps to Go Live (`$0`)

1. Push this repository to GitHub (`main` branch).
2. In GitHub → **Settings → Pages → Build and deployment**, set **Source** to **GitHub Actions**.
3. The included [`deploy-pages.yml`](../.github/workflows/deploy-pages.yml) publishes `web-deploy/` automatically.

## iPhone Setup ("Add to Home Screen")
- Open the live HTTPS link in Safari on iPhone.
- Tap **Share → Add to Home Screen** — launches full-screen in **landscape** with the coral **NK** icon.
- **Privacy:** Your street address stays strictly in your own phone's `localStorage` and is never sent to GitHub Pages, never cached by `sw.js`, and never included in **Share via Text** links.

## Local Test Before Deploying
```bash
python3 -m http.server 8080 --directory web-deploy
```
*(Remember: `localhost` works for desktop testing; GitHub Pages gives HTTPS so friends can open it via iMessage/SMS and install as a PWA.)*
