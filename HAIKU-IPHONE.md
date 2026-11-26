# Match a dinner request with Claude Haiku

Open **Start Haiku for iPhone.command** on your Mac. Enter an Anthropic API key at the hidden prompt, or run the launcher from a Terminal that already has `ANTHROPIC_API_KEY` exported. The key stays with the Mac process. The launcher prints a private pairing link.

On the same Wi-Fi, open **Pantry Plan → More options (…) → Connect Haiku** on the iPhone. Paste the link, tap **Save pairing**, and allow local network access when iOS asks. The Mac session lasts one hour and accepts up to twelve food requests. Keep its Terminal open during the session. To pair again, start a new session and replace the link on the phone.

On **What do you like to eat?**, type a request such as “pasta, no chicken” and tap **Find dinners with Haiku**. The Mac sends the note and the six pilot recipes to the Anthropic Messages API. Review the dishes to prioritize, dishes to skip, and any unmatched foods. **Continue** keeps that result with the week. Next week can reuse it locally. Changing the note lets you request a fresh match. **Use my picks only** keeps planning available when Haiku is offline.

The Mac authenticates the phone with its session token. The phone checks the paired Mac’s TLS certificate before sending the note. Pantry Plan still computes servings, package quantities and budget locally. This connection is for a phone and Mac sharing a private network.

The gateway uses Claude Haiku 5.5 (`claude-haiku-5-5`). [Anthropic model reference](https://platform.claude.com/docs/en/models/haiku-5-5/overview)

## Dinner discovery on iPhone

Open **Plan → Find a dinner**. Dinner and week requests first use the on-device catalog. If a recipe request needs a new dish, **Ask Haiku for a new recipe** opens a review step. Tap **Find dinners** there to send the entered words. Each returned recipe is checked against the grocery catalog before review. Prices and amounts needed for the week are calculated locally. The recipe reference photo stays on the device.
