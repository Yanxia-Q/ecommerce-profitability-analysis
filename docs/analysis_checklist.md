# Analysis checklist

## Before the analysis
- [ ] Which table is the source of truth, and at what level (one row = what)?
- [ ] Do I need a join? If yes: check no rows are lost or duplicated (row counts, LEFT JOIN null check)
- [ ] Which rows should be excluded? (cancelled/returned orders, test data, outliers)
- [ ] Is every group big enough to be reliable? (count rows per group)
- [ ] Define every vague term (high, heavy, loyal, big) with a threshold and its reason: purpose → measure → reference point → check the data → test sensitivity → document

## Writing the query
- [ ] Do the parts add up to the total?
- [ ] ELSE 'unassigned' in CASE WHEN, to catch gaps
- [ ] Round only for display, and apply thresholds/flags to unrounded values
- [ ] Break long queries into named steps (CTEs) that can be checked one at a time

## Interpreting the result
- [ ] Compare with a baseline: "compared with what?"
- [ ] Every percentage: "% of what?"
- [ ] Calculate differences instead of eyeballing them
- [ ] Could something else explain it? (product mix, timing, customer type)
- [ ] Does the result look too neat? (synthetic data, generation rules)
- [ ] Write the hypothesis down before looking, and accept it when the data says no
- [ ] A "no difference" result is a finding too: say it clearly

## Writing it up
- [ ] Start with why the business cares
- [ ] Units and currency on every number
- [ ] Every number is followed by a sentence saying what it means
- [ ] Finding → recommendation → limitations
- [ ] Before/after comparison whenever a filter or assumption changes
