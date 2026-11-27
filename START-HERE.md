# Open Easy Dinners

This version runs on your computer. It needs Node.js 20 or newer from [nodejs.org](https://nodejs.org/), with no dependency installation.

1. On Mac, open **Start Pantry Plan.command**. On Windows, open **Start Pantry Plan.bat**.
2. The launcher starts the local app and opens your browser when it is ready.
3. Keep the terminal window open while using the local server. Press Ctrl+C there to stop it.

If you prefer a terminal, run `node scripts/open-app.js` from this folder. If port 5173 is already in use, stop the other local app server before starting this one.

## Prices and your data

Demo prices are fictional. Recorded prices are dated observations you enter; neither is a live Walmart quote. A budget estimate excludes tax, fees and deposits. Pantry quantities are your inputs, not a real inventory connection.

Your saved information belongs to the browser and device where you enter it. Clearing browser data, using a different browser or closing a guest session can remove or separate it. Use the app's backup export before relying on stored shopping history.

## Install on a phone

The local address `127.0.0.1` reaches the computer you are currently using. Opening that address on a phone will not reach this computer.

Phone installation needs an HTTPS-hosted copy of the app. That hosting step is separate from this local build. Once hosted, use Safari's **Share → Add to Home Screen** on iPhone, or the browser's installation menu on supported Android browsers. Installation options vary by browser.

The app's bundled sample recipes have not been kitchen-tested or reviewed for nutrition or allergens. Check ingredients yourself. This version plans selected dinners, not a complete diet.
