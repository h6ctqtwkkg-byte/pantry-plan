# Live AI wiring check

One paid request through the real gateway to Anthropic, then through Pantry Plan's validators. It tests the wiring only, not meal quality. It doesn't change the app or any saved data.

## Run it

In the **same Terminal** where you exported `ANTHROPIC_API_KEY`, paste this one command:

```bash
node "/Users/nbrew/Documents/Codex/2026-11-01/i-want-to-make-money-with/Grocery Budget App/scripts/check-live-ai.js"
```

Each run makes one paid request, so run it again only if you mean to. Don't paste your key into chat or a file. When you're finished, close that Terminal window so the key isn't left exported.

## What it does

| Limit | Setting |
|---|---|
| Model | `claude-haiku-5-5`, set in the script |
| Requests | One provider call. No retries or fallback model; concurrency, per-minute and per-day limits are all 1 |
| Time | 55 s provider limit, 60 s overall |
| Output | At most 4,096 tokens, effort `low` |
| Network | Gateway on an ephemeral `127.0.0.1` port, stopped before the script exits |
| Request | Fixed benign text ("Simple weeknight dinners.") and the sample catalog. No personal data |
| Printed | Pass or fail, model, candidate count and recipe IDs, time, and sanitized error codes. Never the key, the request, the model's text or provider error bodies |

**Cost:** at the documented base rates of $0.10 per million input and $0.50 per million output tokens, 4,096 output tokens cost about $0.002. The input is a few thousand tokens at most, so a run should be well under one cent. This is an estimate. The script doesn't report token counts; the Anthropic Console shows actual usage and charges. A refused or failed request may still be billed. The gateway's limits cap requests and tokens, not dollars, so your $5 Console limit is the real ceiling.

## Why this model

`claude-haiku-5-5` is the lowest-priced current model. It supports structured outputs (`output_config.format`) and `output_config.effort`, and it won't retire before October 7, 2027. That is enough to prove the key, request format, schema and validators work end to end. It doesn't show which model should serve shoppers, which still needs an evaluation set.

Checked against official docs on November 2, 2026:
- [Models overview](https://platform.claude.com/docs/en/about-claude/models/overview)
- [Structured outputs](https://platform.claude.com/docs/en/build-with-claude/structured-outputs)
- [Effort](https://platform.claude.com/docs/en/build-with-claude/effort)
- [API versions](https://platform.claude.com/docs/en/api/versioning) (`2026-10-21`)

The meal draft schema fits the documented limits: 1 `anyOf`, no optional parameters, no numeric or length constraints. Only a real run can confirm the API accepts it.

## Reading the result

| Output | Meaning | Next step |
|---|---|---|
| `PASS` | A real draft passed validation | Send the output to the coordinator; it holds no secrets |
| `ANTHROPIC_API_KEY is not set` or `malformed` | Nothing was sent | Export it in this Terminal and rerun |
| `provider_auth_failed` | The key was rejected | Check the key and its workspace |
| `provider_rate_limited` | A rate or spend limit was hit | Check the Console |
| `provider_rejected_request` | The API refused the request format | Report it; don't retry |
| `provider_model_unavailable` | The key can't use this model | Report it |
| `invalid_model_output`, `output_truncated`, `model_refused` | The call worked, but the draft wasn't usable | Report it, including any code in parentheses |
| `provider_timeout`, `deadline_reached`, `provider_unavailable`, `provider_unreachable` | No usable reply in time | Rerun later only if you choose to |
