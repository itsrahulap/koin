# Contributing to Koin

Thanks for helping. Bug reports, fixes and small improvements are all welcome.

## Before you start

- **Bugs:** open an issue with the steps, what you expected, your device and Android version.
- **Features:** open an issue first, so we can agree on it before you write code. Koin is meant to stay small.
- **Never attach real financial data.** Make up a few entries that reproduce the problem.

## Set up

You need Flutter 3.50.1 (the version CI uses), JDK 17 and an Android device or emulator.

```sh
git clone https://github.com/itsrahulap/koin.git
cd koin
flutter pub get
flutter run
```

## Where things live

See [Project layout](README.md#project-layout). Money is stored as whole paise (`int`), never as a floating point number.

## Making a change

1. Branch from `main`.
2. Keep the change focused, and follow the style of the code around it. Code has no comments by default.
3. Run `flutter analyze --no-fatal-infos`. CI runs it and builds the app.
4. Try your change on a device or emulator. If you touched balances, card bills, budgets or import, check the totals by hand.
5. `flutter test` is available and worth running for logic changes. CI does not run it.
6. Open a pull request and fill in the template. Add screenshots for visible changes.

Commit messages are one short summary line, with an optional bullet list below.

## Design rules

- No tap ripples.
- Deleting asks for confirmation. Saving and going back do not.
- Data stays on the phone. Do not add analytics, accounts or network access.

## Licence

By contributing you agree that your work is released under the [MIT licence](LICENSE).
