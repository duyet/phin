# Plan to go live

Tick a line only when it is done and checked. **Owner** marks what needs you: Apple has
no API for it, or it is your decision.

## 1. The game

- [x] Twelve drinks, café and relaxed mode, your own drink
- [x] Music, drop melody, gold seals, regulars, cup of the day
- [x] CI passes on iPhone and iPad
- [ ] **Owner:** play 0.1.x from TestFlight on a real iPhone. Listen to the music, try the
      drop timing, feel the haptics, and watch the first cup for stutter
- [ ] Fix what that finds
- [ ] One pass with VoiceOver, Reduce Motion and the largest text size on a device

## 2. The website, phin.duyet.net

- [x] Home, support, privacy and terms pages
- [x] The app links to them (from 0.1.1)
- [ ] Put the App Store link on the home page after approval

Deploy: `CLOUDFLARE_ACCOUNT_ID=... npx wrangler deploy --config site/wrangler.jsonc`

## 3. App Store Connect

- [x] Name, subtitle, description, keywords and addresses from `store/listing.md`
- [x] Categories, age rating (`store/age-rating.md`), content rights, copyright
- [x] Screenshots for iPhone 6.9-inch and iPad 13-inch, from the CI artifacts
- [x] Price USD 2.99, and countries. On sale everywhere except China mainland, which
      asks for a game licence. Vietnam was switched on by the owner on 2026-12-26
- [x] Review notes (`store/review-notes.md`) and contact details
- [x] Vietnamese name, text and screenshots from `store/listing.vi.md`
- [x] Build 0.1.1 (4) chosen
- [x] **Owner:** App Privacy: "No, we do not collect data from this app", then Publish
- [x] **Owner:** Business: sign the Paid Apps Agreement, and fill in tax and bank. A paid
      app cannot go on sale without this
- [x] **Owner:** Business: say whether you are a trader under the EU Digital Services Act.
      A trader's contact details are shown on the App Store page

## 4. Submit and launch

- [x] Submitted 0.1.1 (4) for review on 2026-12-26
- [ ] Answer App Review if they ask something
- [ ] Release it by hand after approval, check the store page and the price, and buy it once
- [ ] Add the App Store link to the website and the README

## Next versions

- Versions stay at 0.1.x. Change `MARKETING_VERSION` in `project.yml`, merge to `main`, then
  push a matching tag such as `v0.1.1`. Build numbers go up by themselves.
- After the upload, run the **App Store** workflow from `main`: `gh workflow run appstore.yml -f steps=status`
  to look, then `-f steps=prepare` and `-f steps=submit`. The texts come from `store/listing.md` and
  `store/listing.vi.md`, "What's New" from their `## What's new (version x.y.z)` section. `-f steps=diff`
  shows what differs, and `-f steps=promo` sets only the promotional text, also on a live version.
- Releases are built on GitHub's `xcode-27` pool: App Store Connect wants the iOS 27 SDK from April 2027.
- Signing uses the `release` environment: `APPLE_TEAM_ID`, `APP_STORE_CONNECT_ISSUER_ID`,
  `APP_STORE_CONNECT_KEY_ID` and `APP_STORE_CONNECT_PRIVATE_KEY` (a Team key with the Admin
  role). Only `main` and `v*` tags can use it. Never commit a key.
- If CI says that Xcode is missing, the runner image has moved on. Update
  `tools/select-xcode.sh` to one of the versions that the log lists.
