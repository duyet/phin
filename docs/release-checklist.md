# Release checklist

What only the owner can do, in order. Everything else is automated.

## 1. Repository

- [ ] Create an empty public repository named `phin` and push `main`. If you use another
      name or account, change the addresses in `App/Sources/UI/Theme.swift`, `docs/`,
      `store/listing.md` and `README.md`.
- [ ] Choose a licence and add a `LICENSE` file, or leave it out to keep all rights.
- [ ] Settings > Actions > General: require approval for workflows from outside
      contributors, and set workflow permissions to read only.
- [ ] Settings > Pages: deploy from branch `main`, folder `/docs`. Open the privacy and
      support pages once to check them.
- [ ] Wait for CI to pass, then look at the `screenshots-*` artifacts. This is the first
      time the app is compiled and seen, so check every picture.

## 2. Apple Developer and App Store Connect

- [ ] Have an active Apple Developer Program membership.
- [ ] Sign the Paid Apps Agreement and fill in tax and banking (App Store Connect >
      Business). A paid app cannot go on sale without this.
- [ ] Register the App ID `net.duyet.phin` (Certificates, Identifiers & Profiles). It
      needs no extra capabilities.
- [x] Create the app in App Store Connect: iOS, English (U.S.), bundle ID
      `net.duyet.phin`, SKU `phin-ios`. The store name is "Phin: Slow Coffee", because
      "Phin" was taken; the home-screen name stays "Phin".
- [ ] Create a **Team** API key (Users and Access > Integrations > App Store Connect
      API) with the **Admin** role, which cloud signing needs. Download the `.p8` file;
      Apple lets you do that only once. Never commit it.

## 3. Release environment

- [ ] Settings > Environments > New environment: `release`.
- [ ] Add yourself as a required reviewer, and allow only the branch `main` and tags `v*`.
- [ ] Add these as **environment** secrets, not repository secrets:

| Secret | Value |
|---|---|
| `APPLE_TEAM_ID` | 10-character Team ID from your membership page |
| `APP_STORE_CONNECT_ISSUER_ID` | Issuer ID shown above the list of API keys |
| `APP_STORE_CONNECT_KEY_ID` | Key ID of the API key |
| `APP_STORE_CONNECT_PRIVATE_KEY` | The whole text of the `.p8` file, including the BEGIN and END lines |

## 4. TestFlight

- [ ] Actions > Release to TestFlight > Run workflow, and approve it. Pushing the tag
      `v0.1.0` does the same.
- [ ] Install it from TestFlight and play on a real iPhone. Check the things a simulator
      cannot show: haptics, sound with the silent switch, smoothness, and VoiceOver.

## 5. Submit

- [ ] Fill in the text from `store/listing.md`, the answers from `store/age-rating.md`
      and the notes from `store/review-notes.md`.
- [ ] Upload the `store-*` pictures from the CI artifacts. The app runs on iPad, so both
      the iPhone 6.9-inch and iPad 13-inch sets are needed.
- [ ] Set the price to USD 2.99 and choose the countries.
- [ ] Say whether you are a trader under the EU Digital Services Act. Traders must show
      contact details on the App Store page.
- [ ] Add your contact details for App Review, choose the build, and submit.

## Next versions

- Versions stay at 0.1.x. Change `MARKETING_VERSION` in `project.yml`, merge to `main`, then push a matching tag.
  Build numbers go up by themselves.
- If CI says that Xcode is missing, the runner image has moved on. Update
  `tools/select-xcode.sh` to one of the versions that the log lists.
