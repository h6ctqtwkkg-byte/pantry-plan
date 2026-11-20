# Native AI trial

Try real AI suggestions in the Pantry Plan app on a Mac simulator. This is a short local trial, not a public release.

## 1. Start the gateway

In the **same Terminal** where you exported `ANTHROPIC_API_KEY`, paste this one command and leave it running:

```bash
node "/Users/nbrew/Documents/Codex/2026-11-01/i-want-to-make-money-with/Grocery Budget App/scripts/try-native-ai.js"
```

Starting it costs nothing. It makes no AI call until you ask for suggestions in the app.

## 2. Connect the app

Open Pantry Plan in the iOS Simulator; the coordinator can open it for you.

1. Tap the gear icon to open **Settings**.
2. Under **AI connection**, enter exactly `http://localhost:8787`, not `127.0.0.1`.
3. Tap **Save AI gateway**, then **Done**.

## 3. Try it on the Plan tab

1. Under **Suggestions from AI**, type what you'd like, such as "quick dinners, no beans". Don't include private or medical details, because your words go to Anthropic.
2. Tap **Get suggestions**. Terminal shows `AI request 1 of 5 sent`. You can tap **Cancel** while it runs.
3. Review the suggestions. Turn off any you don't want. Open **See what AI changed** on an adapted recipe to compare it with the original.
4. Tap **Plan with kept suggestions**. The app, not the AI, works out packages and prices.

## 4. Stop

Press **Ctrl-C** in Terminal, then close that window so the key isn't left exported. The trial also ends itself. After that, asking for suggestions shows "AI not connected", and the regular planner still works. Ask the coordinator to shut down the simulator to save battery.

## Automatic limits

| Limit | Setting |
|---|---|
| AI requests | 5 in total per run, 2 per minute, one at a time. Starting it again gives another 5 |
| Running time | Stops by itself after 15 minutes. Stopping cancels any active request |
| Each request | `claude-haiku-5-5`, effort `low`, at most 4,096 output tokens, 55 s limit, no retries |
| Network | This Mac only (`127.0.0.1:8787`). If that port is taken, it won't start |

**Cost:** my estimate is under one cent per request and under five cents for a full run, based on the documented base rates. The Anthropic Console shows actual charges. These limits cap requests and tokens, not dollars, so your Console spend limit is the real ceiling.

## What this trial doesn't do

- **Prices are not real.** Demo prices are fictional, and recorded prices are your own notes.
- **No store is connected.** The Store check shows "Not connected", and **Send to store** stays disabled.
- **Recipes are unvalidated samples.** AI adaptations have not been tested or reviewed. Leaving out an ingredient isn't an allergy check, so always read product labels.
- **Simulator only.** A physical iPhone can't reach this gateway, because `localhost` on the phone means the phone itself.

## If something goes wrong

| What you see | Meaning | Next step |
|---|---|---|
| `Not started: ANTHROPIC_API_KEY is not set` | Wrong Terminal, or the key isn't exported | Use the Terminal with the key |
| `Not started: port 8787 ... already in use` | Something else is on that port | Stop it and run the command again |
| App says "AI not connected" and Terminal shows **no** `AI request` line | The app didn't reach the gateway, so nothing was charged. The gateway may be stopped, or the address may be wrong. If not, iOS may be blocking the connection (see below) | Check that Terminal is still running and the address is `http://localhost:8787`. If it still fails, tell the coordinator |
| App says "AI not connected" and Terminal **does** show a line | Anthropic rejected or couldn't take the call. Terminal shows a `[gateway]` code | Share that code; it holds no secrets |
| App says the limit was reached | The trial's limit or a provider limit was hit | Wait a minute, or restart if all 5 are used |

**About the address:** since iOS 17, [App Transport Security blocks plain connections to IP addresses by default](https://developer.apple.com/documentation/bundleresources/information-property-list/nsapptransportsecurity/nsallowslocalnetworking), and this app has no exception. Apple describes this change for IP addresses only, so `localhost` should work. That hasn't been tried in the simulator yet. If a real run shows it's blocked, the fix is a debug-only exception scoped to `localhost`, plus a rebuild. It won't be added unless that happens, and arbitrary loads stay off.
