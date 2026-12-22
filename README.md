# Timesheet Punch Pair Audit

Pair clock-in and clock-out events, calculate elapsed minutes, and flag duplicate or unmatched punches.

![Synthetic sample run](docs/demo.webp)

## Run

Install PowerShell 7.5 or newer and run this from the project directory.

```sh
pwsh -NoProfile -File app.ps1 sample.json
```

Each punch uses an employee ID, an in or out action, and an ISO 8601 timestamp with seconds and an explicit offset. Each employee's events are ordered by instant, with original row order breaking ties. A duplicate clock-in keeps the first clock-in open. Unmatched and duplicate rows appear in the report.

## Verify

Run `python check.py` with Python 3.11 or newer to check the complete sample output and invalid input handling.

## Report field `totalMinutes`

Combined time for all matched shifts, rounded once to two decimals after summing seconds.

Supply a single JSON object. A surrounding array is rejected even if it contains just one object.
