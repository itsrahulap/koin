# Koin QA: functionality and test cases

- **Build:** release APK; first run on commit `3244641`, retest on the uncommitted fixes
- **Device:** `kanakku` emulator, Android 16, 1260x2800, app data cleared first
- **Result:** Pass, Fail or Not run. **How:** E = on the emulator, L = temporary logic test (no UI), C = code reading only

## Summary

**53 of 59 cases pass, 6 fail** on the current code (uncommitted). The first run on `3244641` had 18 failures.

Save and discard confirmations were then removed on your request. That includes the warning for backdated repeating entries, so that High bug is open again.

**Verdict: 8 / 10.**

## Open bugs

| Severity | Bug | Cases | Suggested fix |
|---|---|---|---|
| High | A backdated repeating entry creates every missed entry at once, with no warning and no bulk undo (accepted when save confirmations were removed) | EN-12 | Restore only this one warning, or add entries from today only |
| Low | Deleting an older bill payment does not mark that month unpaid | BL-06 | Warn that the due date will not move back |
| Low | Activity can page into empty future months | AV-01 | Disable Later at the current period, as Insights does |
| Low | A wrong erase word closes the dialog silently | DA-06 | Say nothing was erased, and label the button Erase |
| Low | "₹0 less than by this day last month" | HM-01 | Say "Same as by this day last month" |
| Low | One-day "Biggest day" chart is a solid black block | IN-01 | Hide the chart below two days, or cap bar width |

## Suggestions

1. Sign release builds with your own key. They use the debug key now, so a build from another computer cannot update the app without erasing data.
2. Remind the user to back up, for example when the last backup is over 30 days old.
3. Offer starter budgets or a clear "Add budget" button on the empty Budgets screen. Today it is one line and a small +.
4. Let the week start on Monday as an option. It is fixed to Sunday.
5. Add an app lock (fingerprint or PIN), since the app holds bank balances.
6. Add automated tests for card billing, repeating entries and import. There are 6 tests for money logic today.

## Not tested

Physical phone, iOS, TalkBack, wallet-backup import, choosing a file in the import picker, restoring through the screens, reordering accounts, renaming and deleting through the category screens, budget history and charts, card payment flow, upgrade from an older version.

## Functionality

| Area | What the app does |
|---|---|
| Onboarding | Welcome, then Start fresh, Bring my data, or Restore a backup |
| Accounts | Banks, one default Cash, credit cards (limit, bill day, due day, last 4). Add, edit, correct balance, delete, reorder, set default |
| Entries | Spend, income, transfer with keypad, date, note, category, repeat. Edit, duplicate, delete with undo |
| Categories | Spend and income categories with subcategories and icons. Add, rename, delete |
| Home | Month spend, comparison, money and card totals, month chart, upcoming dues, top categories, recent entries |
| Activity | Day, Week, Month, Year, All; money in and out; search with recent words |
| Insights | Week, Month, Year, All; headline, biggest day, most often, pace, category detail |
| Budgets | Day, week, month, year or one-time limits by category and account; period history and charts |
| Card billing | Statement and due dates, confirm or edit amount due, pay card |
| Bills | Once, monthly, yearly; pay, skip, edit, delete; card dues listed |
| Repeating entries | Weekly, monthly, yearly; created automatically; stop |
| Data | JSON backup and restore, CSV export and import, wallet-backup import, erase all |
| Themes | Six themes, follow phone light or dark, launcher icon follows theme |

## Test cases

| ID | Test case and steps | Expected | Result | How | Notes |
|---|---|---|---|---|---|
| ON-01 | First launch, tap Continue | Three start options | Pass | E |  |
| ON-02 | Press system back on the options screen | Returns to intro | Pass | E |  |
| ON-03 | Start fresh | Accounts setup opens, Cash exists | Pass | E | Cash tab shows ₹0 |
| AC-01 | Save an empty bank form | Name error, nothing saved | Pass | E |  |
| AC-02 | Add a bank with opening balance 10000 | Listed with ₹10,000 | Pass | E |  |
| AC-03 | Add a second bank with the same name in another case | Rejected | Pass | E |  |
| AC-04 | Type 3 digits in Last 4 and save | Rejected | Pass | E |  |
| AC-05 | Add a card with bill day 0 and due day 32 | Both rejected | Pass | E |  |
| AC-06 | Add a card: limit 50000, spent 5000, bill day 15, due day 5 | ₹45,000 available | Pass | E |  |
| AC-07 | Change a field in the account form, press back | Closes without asking (your decision) | Pass | E |  |
| AC-08 | Delete an account that has entries | Blocked with a reason | Pass | E |  |
| EN-01 | Save a new spend with no amount | "Enter an amount" | Pass | E |  |
| EN-02 | Save an amount with no category | "Choose a category" | Pass | E |  |
| EN-03 | Keypad: 1.234 and 10 digits | Capped at 2 decimals and 9 digits | Pass | L |  |
| EN-04 | Add a spend of 250.50 in Food | Home total and bank balance update | Pass | E |  |
| EN-05 | Tap Save three times quickly | One entry | Pass | E |  |
| EN-06 | Spend more than the Cash balance | Saves without asking (your decision) | Pass | C |  |
| EN-07 | Add income | Balance rises, shown under Money in | Pass | E |  |
| EN-08 | Transfer bank to cash | Both balances move, spend total unchanged | Pass | E |  |
| EN-09 | Edit an entry, press back | Closes without asking (your decision) | Pass | C |  |
| EN-10 | Delete an entry, tap Undo | Entry returns | Pass | E |  |
| EN-11 | Open date picker on a new entry | Future days cannot be picked | Pass | E |  |
| EN-12 | Pick Monthly or Weekly repeat with a date far in the past | Warns how many entries will be created | Fail | E | No warning since the save confirmations were removed; all entries are created at once |
| EN-13 | Open the date picker, keep the same date, press OK, then back | Closes without asking | Pass | C | Prompt removed |
| IN-01 | Insights with spending on one day only | Biggest day chart looks like a chart | Fail | E | One solid black block |
| NV-01 | Set Activity to Year, visit Home, return | Range returns to Month (by design) | Pass | C | Tabs rebuild on switch so entrance animations replay |
| NV-02 | Set Insights to Year, visit Home, return | Range returns to Month (by design) | Pass | C | Tabs rebuild on switch so entrance animations replay |
| NV-03 | Scroll Home, visit another tab, return | Starts at the top (by design) | Pass | C | Tabs rebuild on switch so entrance animations replay |
| NV-04 | Press back on Activity tab | Returns to Home | Pass | E |  |
| AV-01 | Activity: tap Later repeatedly on Month | Stops at current month | Fail | E | Reached March 2027 |
| AV-02 | Search "spend" (the app's word for expenses) | Lists spends | Pass | E | Retested: "spend" lists spends |
| AV-03 | Search by note | Matching entry and total | Pass | E |  |
| AV-04 | Search text with no match | "No entries" | Pass | E |  |
| HM-01 | Spend equals the same days last month | Sensible wording, not "₹0 less" | Fail | C | Code prints "₹0 less than by this day last month" |
| CT-01 | Add a category with a duplicate name | Rejected | Pass | E |  |
| CT-02 | Delete a category that has its own budget | Budget removed or user told | Pass | E | Retested: warns, then deletes the budget |
| BU-01 | Open Budgets on a fresh install | Sensible starting state | Pass | E |  |
| BU-02 | Save a budget with no name or amount | Rejected with a message | Pass | E |  |
| BU-03 | Change a budget, press back | Closes without asking (your decision) | Pass | C |  |
| BL-01 | Save an empty bill | Rejected with a message | Pass | E |  |
| BL-02 | Add a monthly bill due today, pay it | Entry added, due moves one month | Pass | E |  |
| BL-03 | Pay the same bill again | Warns it was already paid | Pass | E | Says "Already paid on 25 Dec" |
| BL-04 | Fill a new bill, press back | Closes without asking (your decision) | Pass | C |  |
| BL-05 | Bill due on the 31st across February | Returns to 31st in March | Pass | L |  |
| BL-06 | Pay twice, delete the older payment | That month shows unpaid again | Fail | L | Due date stays ahead; the older month is never asked again |
| CD-01 | Card with bill and due day 31 in February | Statement 28 Feb, due 31 Mar | Pass | L |  |
| DA-01 | Export JSON, restore | Same data, no duplicates | Pass | L |  |
| DA-02 | Export CSV, import into the same data | No duplicates | Pass | L |  |
| DA-03 | Import bad date, huge amount, empty account | Clear message with line number | Pass | L |  |
| DA-04 | Import a file that is not a backup | Clear message | Pass | L |  |
| DA-05 | Export backup opens the system save screen | File can be saved, backup date shown | Pass | E |  |
| DA-06 | Erase all: type a wrong word | Nothing erased, user told why | Fail | E | Dialog closes, no message |
| TH-01 | Change theme, go Home, reopen from recents | App resumes, new icon | Pass | E | Retested: stays in recent apps, icon changes |
| DV-01 | Font size 2.0: Home and New entry | Readable, Save reachable | Pass | E |  |
| DV-02 | Landscape: New entry | Keypad and Save reachable | Pass | E | Retested: two columns, all on screen |
| DV-03 | Small screen 720x1280: Welcome and New entry | Nothing clipped or unreachable | Pass | E | Retested: keypad and Save on screen |
| DV-04 | Force stop and reopen | Data kept | Pass | E |  |
| DV-05 | Cold start time | Under 1 second | Pass | E | About 210 ms activity launch (am start -W) |
| DV-06 | 3000 random events | No crash or ANR | Pass | E | No crash or ANR |
