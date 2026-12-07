# 8. Updated Budget

The updated budget (or budget to date) is the expression of the changes that occur during the course of the project. At the start of the implementation, it is identical to the initial budget presented in [section 7](07-detailed-budget.md); it will then be revised every week by the acting project manager to take into account minor contingencies internal to a package, changes affecting several packages and, where applicable, cost overruns at the project level.

Weekly tracking is kept in the “Budget à jour” (updated budget) tab of the Planification_calculs.xlsx workbook, based on the rates, durations and costs of the Budget tab. Each week, the acting project manager enters the hours actually worked per package, the supplies actually purchased and, if applicable, the approved budget changes. From these, the workbook derives the updated budget of each package, the actual cost to date, the remaining amount to commit, the forecast at completion and the variance from the budget.

Changes are classified into three levels. A minor contingency internal to a package is absorbed by that package's budget and simply recorded. A change affecting several packages results in a budget transfer between the packages concerned, with no effect on the total. A project-level cost overrun is charged to the affected package and drawn from the 10 % contingency reserve; if it exceeds the remaining reserve, the total budget increases by the same amount and the variance is reported in that week's meeting report.

Progress is also tracked in hours: the cumulative actual hours are compared, week after week, with the planned hours of the initial S-curve ([section 9.4](09-initial-planning.md)), which makes it possible to detect a delay before it turns into a cost overrun. The tab includes a chart comparing the planned and actual cumulative hours, as well as a dated log of the approved budget changes, with their level and their approver.

The following table presents the situation at week zero, before the start of the implementation: the updated budget is identical to the initial budget and no actual cost has been incurred yet.

| Indicator                              | Value   |
| -------------------------------------- | ------- |
| Internal cost — initial budget         | $9,152  |
| Internal cost — updated budget         | $9,152  |
| Actual cost to date                    | $0      |
| Remaining to commit (before reserve)   | $8,320  |
| Remaining contingency reserve          | $832    |
| Total price offered to the client      | $15,796 |
| Projected gross margin                 | $6,644  |

## Earned Value at Week 13 (December 7, 2026)

The S-curve of the "Budget à jour" tab compares, each week, the budgeted cost of the work scheduled (CBTP), the actual cost of the work performed (CRTE) and the budgeted cost of the work performed (CBTE, the earned value). These figures come from the team's current workbook, [`Planification_calculs.xlsx`](Planification_calculs.xlsx).

| Week | S6 | S7 | S8 | S9 | S10 | S11 | S12 | S13 |
| ---- | -- | -- | -- | -- | --- | --- | --- | --- |
| CBTP ($) | 301 | 603 | 1,254 | 1,906 | 3,294 | 4,683 | 5,985 | 6,686 |
| CRTE ($) | 430 | 940 | 1,630 | 2,320 | 3,535 | 4,825 | 5,740 | 6,205 |
| CBTE ($) | 492 | 1,087 | 1,849 | 2,258 | 3,593 | 5,276 | 6,344 | 6,711 |

At week 13, the schedule performance index (CBTE ÷ CBTP) is 1.00 and the cost performance index (CBTE ÷ CRTE) is 1.08: the project is on schedule and slightly under budget.

| Budget at week 13                       | Value             |
| --------------------------------------- | ----------------- |
| Actual cost to date                     | $6,205 (244 h)    |
| Forecast at completion (before reserve) | $8,445            |
| Contingency reserve used                | $0 of $832        |
| Projected gross margin                  | $6,519 (41.3 %)   |

The forecast exceeds the packages' budget ($8,320) by $125, all in Package 3 (Linux services), which the contingency reserve covers.

On December 7, the earned value was corrected. It had dropped from week to week (down to $1,785 at week 13) because the progress table was filled week by week: a finished task went back to 0 the next week, and the management and testing tasks were marked 100 % from the start. The table is now cumulative (a finished task stays at 100 %), management progresses by 10 % a week, testing starts at week 14, and T0.4 costs $200 as in the task list instead of $240. Cell A83 of the tab lists these assumptions.
