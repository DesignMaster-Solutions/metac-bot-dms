# API contract checked on 2026-11-02

Primary source: [Metaculus forecast serializers](https://github.com/Metaculus/metaculus/blob/main/questions/serializers/common.py), blob `bb24ac1b255220075ca2ac7f4105c3c392ce7803`.

- Multiple-choice current options must each have probability in [0.001, 0.999] and sum to 1.
- Numeric/discrete CDF length is inbound outcome count + 1, normally 201.
- After API rounding, each inbound probability increment is at least 0.01/count and at most 40/count.
- Closed endpoints are exactly 0 and 1; open endpoints retain at least 0.001 tail mass.
- The template's linear/log grid transform is used. Quantiles use nominal units; scaling metadata is included verbatim in the prompt.

[Comment service](https://github.com/Metaculus/metaculus/blob/main/comments/services/common.py) accepts a private comment before a forecast. `included_forecast=true` attaches the latest forecast if one exists, otherwise none. Our comment carries the aggregate and each rationale itself; sending it first avoids publishing without reasoning if the comment call fails.

## Checks on 2026-12-23

Authenticated reads returned nine open questions in the unscored testing area.
For [closed post 46820](https://www.metaculus.com/questions/46820/), the bot's
latest forecast for question 47078 had 201 CDF points. The listing outage tests
use synthetic questions and mocked writes. No scored question is needed to run
those tests.

The [FutureEval rules](https://www.metaculus.com/notebooks/38928/ai-benchmark-resources/) require automated forecasts and reasoning. MiniBench and Fall receive a single forecast per question. Failed or ambiguous writes remain recorded without automatic retry. Account creation and the participant form remain human prerequisites.
