# DMS Metaculus bot

Automatic forecasting with **ChatGPT Codex and Claude subscriptions**, through
`codex exec` and `claude -p`. No human in the forecasting loop. No paid LLM API
keys or SDKs. Derived from [Metaculus's template](ATTRIBUTION.md).

Python 3.11+, macOS, and subscription-authenticated `codex` / `claude` CLIs required.

```sh
uv sync
uv run pytest -q
uv run python metac_bot.py --dry-run
```

The dry run uses three explicitly synthetic API-shaped fixtures, **no web research
and no Metaculus requests**. It still calls the real subscription models. Logs and
state are stored in `runtime/dry-run/`. Repeated runs skip attempted fixtures;
use `--state-dir runtime/another-fixture-run` only for repeatable synthetic tests.
The unit suite is fully offline with mocked subprocesses and HTTP.

## Fall 2026 bot description

I run [dms-forecaster-bot](https://www.metaculus.com/tournament/fall-futureeval-2026/)
every 20 minutes. The scheduler lists open questions from `minibench`,
`fall-futureeval-2026` and `market-pulse-26q4`. For groups it selects open
subquestions and includes the shared resolution text in each prompt.
Each question gets three independent research/forecast rounds (Codex, Claude,
Codex). Live Codex enables web search and Claude enables WebSearch/WebFetch.
Up to six rounds run at a time with a ten-minute timeout each. Ten questions require 30 initial rounds, plus any fallback rounds. The deadline is checked
before each round and again before publishing. Quota failures can reduce coverage.

Aggregation uses the median: binary probabilities clipped to 0.03–0.97,
per-option medians normalized with nonzero mass, and pointwise median numeric CDFs.
Numeric CDFs interpolate nominal quantiles on the API's linear/log grid, with 201
points (discrete: inbound outcome count + 1), open/closed endpoints and bin caps.
A Codex round that fails (usage limit, bad output) is redone once on Claude and
labelled "claude, after codex failed" in the private comment. Other malformed
rounds are dropped. When every round fails before any write, a later cycle can
try again, up to four attempts in total.

A durable attempt marker is written **before inference**, and an exclusive lock
prevents overlapping jobs. MiniBench and Fall allow one forecast per question.
Market Pulse alone permits a refresh, which I schedule once in the last 30 hours
after a successful initial forecast. Private comments
are sent before forecasts. Every prompt, raw response, aggregate, payload and API
receipt is appended to per-question JSONL. Interrupted, failed or ambiguous sends
are never automatically retried, to avoid duplicate forecasts. Preserve `runtime/live/` across runs to enforce the one-forecast rule.
A comment can remain without a forecast if the second write fails. The API flow was
verified with an authenticated bot on four bot-testing-area questions (unscored).

## Changes during the season

| Date (2026) | Change | Commit |
|---|---|---|
| Nov 2 | Started the three-round ensemble. Stopped on empty API pages and handled rate limits on reads. | `a2051b8`, `02512a2` |
| Nov 3 | Added group questions and the Market Pulse refresh. | `392bba3`, `55cd21e` |
| Nov 11–13 | Parsed responses with surrounding text, bounded retries after total inference failure, used the forecast spread to shape numeric tails and added subscription fallbacks. | `cbc5a05`, `6bd3102`, `aefb0e2`, `2253835`, `6ac816b` |
| Dec 5 | Let the scheduler use system Python 3.11+ if its virtual environment disappears. | `c04d29a` |
| Dec 23 | Kept valid pages from other tournaments and earlier pages of the same tournament after a listing error. | [Regression tests](tests/test_bot.py) |

A timeout or HTTP 403 during discovery used to cancel the whole cycle. I now
log the tournament and page offset, process the available questions in deadline
order and exit with status 1 so the incomplete scan stays visible. A question
listed under both policies keeps the single-forecast restriction.

To reproduce the failures offline, run
`uv run pytest -q -k 'tournament_listing_isolation or overlapping_lists'`.
The tests simulate two consecutive cycles with mocked HTTP and models. For a
failed second page they check that three distinct questions still receive one
comment and one forecast each across both cycles.

## Setup for a new installation

A human must create the human Metaculus account, create/link the bot, complete the
participation form and save its token at `~/.config/clauditor/metaculus_token`
with permissions `600`. Do not use `metac-` as the bot account's name: the rules
reserve that prefix for Metaculus-run bots. The repository name is not the account.
The token is read only by the HTTP client, never passed to model subprocesses.
No token means no API calls and no publishing. Environment credentials are removed
from CLI subprocesses, and auth checks require subscription login.

```sh
uv run python metac_bot.py
./install_launchd.sh --print  # inspect only
./install_launchd.sh          # installs StartInterval=1200, no KeepAlive
```

Try it first on unscored questions with
`--tournament bot-testing-area --post-id <id> --state-dir runtime/testing-area`. AskNews is not required;
subscription web search is the default. After free AskNews enrollment, optionally
pass `--asknews-free-token-file /path/to/private-token` (mode 600). The adapter uses
[AskNews news search](https://docs.asknews.app/en/reference), adds context to each
independent round and records failures while continuing subscription web search.
This optional adapter has mocked tests only; no AskNews token was supplied or used.
No paid search fallback is used.

See `evidence/` for actual parser/CDF test failures, passing tests and CLI dry runs.
Private runtime logs are excluded from Git. Keep logs for competition inspection;
Metaculus may publish private comments after questions close.
